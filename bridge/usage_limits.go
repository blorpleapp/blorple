package main

import (
	"bufio"
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"os/exec"
	"sort"
	"strings"
	"sync"
	"time"
)

// Plan limits come from each agent's own command, which signs in by itself.
// The bridge never opens a credential file, and none of these commands runs a
// model, so reading limits uses no quota.

const (
	usageLimitsTimeout = 45 * time.Second
	usageLimitsMaxAge  = time.Minute
)

// UsageLimit is one quota window. UsedPercent is 0-100.
type UsageLimit struct {
	ID            string  `json:"id"`
	WindowMinutes int     `json:"windowMinutes,omitempty"`
	UsedPercent   float64 `json:"usedPercent"`
	ResetsAt      string  `json:"resetsAt,omitempty"`
}

// UsageLimitGroup is a set of windows shared by the same models. Name is empty
// when the limits cover the whole plan.
type UsageLimitGroup struct {
	Name   string       `json:"name,omitempty"`
	Models []string     `json:"models,omitempty"`
	Limits []UsageLimit `json:"limits"`
}

type AgentLimits struct {
	ID   string `json:"id"`
	Name string `json:"name"`
	// "ok" | "no_plan" (signed in, but no plan limits, such as an API key) |
	// "not_reported" (the agent has no way to ask) | "sign_in_required" | "error"
	State  string            `json:"state"`
	Plan   string            `json:"plan,omitempty"`
	Groups []UsageLimitGroup `json:"groups,omitempty"`
	Error  string            `json:"error,omitempty"`
}

type UsageLimitsReport struct {
	CheckedAt time.Time     `json:"checkedAt"`
	Agents    []AgentLimits `json:"agents"`
}

var errNoPlanLimits = errors.New("no plan limits")

type usageLimitsCache struct {
	mu     sync.Mutex
	report *UsageLimitsReport
}

// UsageLimits reads every installed agent's plan limits at once. Callers that
// arrive together share one reading, and one newer than a minute is reused
// unless refresh is set.
func (m *AgentManager) UsageLimits(refresh bool) UsageLimitsReport {
	asked := time.Now()
	m.limits.mu.Lock()
	defer m.limits.mu.Unlock()
	if r := m.limits.report; r != nil {
		if r.CheckedAt.After(asked) || (!refresh && asked.Sub(r.CheckedAt) < usageLimitsMaxAge) {
			return *r
		}
	}
	specs := m.specs()
	results := make([]*AgentLimits, len(specs))
	var wg sync.WaitGroup
	for i, spec := range specs {
		wg.Add(1)
		go func(i int, spec agentAllowSpec) {
			defer wg.Done()
			results[i] = m.agentLimits(spec)
		}(i, spec)
	}
	wg.Wait()
	report := UsageLimitsReport{CheckedAt: time.Now().UTC(), Agents: []AgentLimits{}}
	for _, r := range results {
		if r != nil {
			report.Agents = append(report.Agents, *r)
		}
	}
	m.limits.report = &report
	return report
}

// agentLimits returns nil when the agent is not installed.
func (m *AgentManager) agentLimits(spec agentAllowSpec) *AgentLimits {
	resolved := m.resolveAgentBinary(spec)
	if !resolved.found {
		return nil
	}
	out := &AgentLimits{ID: spec.id, Name: spec.name}
	var read func(context.Context, agentAllowSpec, resolvedAgentBinary) (string, []UsageLimitGroup, error)
	switch spec.id {
	case "agy":
		read = readAntigravityLimits
	case "codex":
		read = readCodexLimits
	case "claude":
		read = readClaudeLimits
	default:
		out.State = "not_reported"
		return out
	}
	if !resolved.runnable {
		out.State = "error"
		out.Error = resolved.diagnostic
		return out
	}
	if !agentSignedIn(spec, resolved) {
		out.State = "sign_in_required"
		for _, key := range specEnvKeys(spec) {
			if m.lookupAgentEnv(key) != "" {
				out.State = "no_plan"
			}
		}
		return out
	}
	ctx, cancel := context.WithTimeout(context.Background(), usageLimitsTimeout)
	defer cancel()
	plan, groups, err := read(ctx, spec, resolved)
	out.Plan = plan
	switch {
	case errors.Is(err, errNoPlanLimits) || (err == nil && len(groups) == 0):
		out.State = "no_plan"
	case err != nil:
		out.State = "error"
		out.Error = err.Error()
		if ctx.Err() != nil {
			out.Error = fmt.Sprintf("%s did not answer in time", spec.name)
		}
	default:
		out.State = "ok"
		out.Groups = groups
	}
	return out
}

// agentCommand prepares one of the agent's own commands, inside its container
// when it lives in one. env must not hold secrets: a container command line
// shows it.
func agentCommand(ctx context.Context, resolved resolvedAgentBinary, args, env []string) *exec.Cmd {
	base := mergePathEnv(append(os.Environ(), env...), resolved.extraDirs...)
	var cmd *exec.Cmd
	if resolved.prootDistro != "" {
		var line strings.Builder
		fmt.Fprintf(&line, `export PATH="%s:$PATH"; `, prootAgentPath)
		for _, kv := range env {
			key, value, _ := strings.Cut(kv, "=")
			fmt.Fprintf(&line, "export %s=%s; ", key, shellSingleQuote(value))
		}
		line.WriteString("exec " + shellSingleQuote(resolved.execBinary))
		for _, a := range args {
			line.WriteString(" " + shellSingleQuote(a))
		}
		cmd = exec.CommandContext(ctx, "proot-distro", "login", resolved.prootDistro, "--", "bash", "-lc", line.String())
	} else {
		bin, prefix := scriptCommand(resolved.execBinary, base)
		cmd = exec.CommandContext(ctx, bin, append(prefix, args...)...)
	}
	cmd.Env = base
	configureExecProcessGroup(cmd)
	cmd.Cancel = func() error {
		killProcessTree(cmd)
		return nil
	}
	cmd.WaitDelay = time.Second
	return cmd
}

// askAgent starts an agent that speaks JSON lines, writes requests, and hands
// each reply to onLine until it reports done. The agent is always stopped.
func askAgent(ctx context.Context, cmd *exec.Cmd, requests []any, onLine func(line []byte) (done bool, err error)) error {
	stdin, err := cmd.StdinPipe()
	if err != nil {
		return err
	}
	stdout, err := cmd.StdoutPipe()
	if err != nil {
		return err
	}
	if err := cmd.Start(); err != nil {
		return err
	}
	defer func() {
		_ = stdin.Close()
		killProcessTree(cmd)
		_ = cmd.Wait()
	}()
	for _, r := range requests {
		data, err := json.Marshal(r)
		if err != nil {
			return err
		}
		if _, err := stdin.Write(append(data, '\n')); err != nil {
			return errors.New("the agent stopped before answering")
		}
	}
	reader := bufio.NewReaderSize(stdout, 64*1024)
	for {
		line, readErr := reader.ReadBytes('\n')
		if len(bytes.TrimSpace(line)) > 0 {
			if done, err := onLine(line); done || err != nil {
				return err
			}
		}
		if readErr != nil {
			if ctx.Err() != nil {
				return ctx.Err()
			}
			return errors.New("the agent stopped before answering")
		}
	}
}

// --- Antigravity: `agy usage --json` ---------------------------------------

func readAntigravityLimits(ctx context.Context, spec agentAllowSpec, resolved resolvedAgentBinary) (string, []UsageLimitGroup, error) {
	cmd := agentCommand(ctx, resolved, []string{"usage", "--json"}, spec.forcedEnv)
	var stdout bytes.Buffer
	cmd.Stdout = &stdout
	err := cmd.Run()
	groups, parseErr := parseAntigravityUsage(stdout.Bytes())
	if parseErr == nil {
		return "", groups, nil
	}
	if err != nil && !errors.Is(err, exec.ErrWaitDelay) && stdout.Len() == 0 {
		return "", nil, errors.New("this Antigravity version cannot report usage (needs 1.5.22 or newer)")
	}
	return "", nil, parseErr
}

func parseAntigravityUsage(data []byte) ([]UsageLimitGroup, error) {
	var reply struct {
		Command struct {
			Data struct {
				Groups []struct {
					Name        string `json:"name"`
					Description string `json:"description"`
					Buckets     []struct {
						ID        string   `json:"id"`
						Window    string   `json:"window"`
						Remaining *float64 `json:"remaining_fraction"`
						ResetTime string   `json:"reset_time"`
					} `json:"buckets"`
				} `json:"groups"`
			} `json:"data"`
		} `json:"command"`
	}
	if err := json.Unmarshal(bytes.TrimSpace(data), &reply); err != nil {
		return nil, errors.New("Antigravity sent an answer this bridge does not understand")
	}
	windows := map[string]int{"5h": 300, "daily": 1440, "weekly": 10080, "monthly": 43200}
	var groups []UsageLimitGroup
	for _, g := range reply.Command.Data.Groups {
		group := UsageLimitGroup{Name: g.Name}
		if _, list, ok := strings.Cut(g.Description, ":"); ok {
			for _, name := range strings.Split(list, ",") {
				if name = strings.TrimSpace(name); name != "" {
					group.Models = append(group.Models, name)
				}
			}
		}
		for _, b := range g.Buckets {
			if b.Remaining == nil {
				continue
			}
			group.Limits = append(group.Limits, UsageLimit{
				ID:            b.ID,
				WindowMinutes: windows[b.Window],
				UsedPercent:   clampPercent((1 - *b.Remaining) * 100),
				ResetsAt:      b.ResetTime,
			})
		}
		if len(group.Limits) > 0 {
			sortLimits(group.Limits)
			groups = append(groups, group)
		}
	}
	return groups, nil
}

// --- Codex: app-server `account/rateLimits/read` ----------------------------

func readCodexLimits(ctx context.Context, spec agentAllowSpec, resolved resolvedAgentBinary) (string, []UsageLimitGroup, error) {
	cmd := agentCommand(ctx, resolved, spec.args, spec.forcedEnv)
	requests := []any{
		map[string]any{"id": 1, "method": "initialize", "params": map[string]any{
			"clientInfo": map[string]any{"name": "blorple", "title": "Blorple", "version": bridgeVersion},
		}},
		map[string]any{"method": "initialized"},
		map[string]any{"id": 2, "method": "account/rateLimits/read", "params": map[string]any{}},
	}
	var plan string
	var groups []UsageLimitGroup
	err := askAgent(ctx, cmd, requests, func(line []byte) (bool, error) {
		var reply struct {
			ID     json.RawMessage `json:"id"`
			Result json.RawMessage `json:"result"`
			Error  *struct {
				Message string `json:"message"`
			} `json:"error"`
		}
		if json.Unmarshal(line, &reply) != nil || string(reply.ID) != "2" {
			return false, nil
		}
		if reply.Error != nil {
			if strings.Contains(strings.ToLower(reply.Error.Message), "chatgpt auth") {
				return true, errNoPlanLimits
			}
			return true, errors.New(firstLine(reply.Error.Message))
		}
		var err error
		plan, groups, err = parseCodexLimits(reply.Result)
		return true, err
	})
	return plan, groups, err
}

func parseCodexLimits(data []byte) (string, []UsageLimitGroup, error) {
	type window struct {
		UsedPercent float64 `json:"usedPercent"`
		Minutes     int     `json:"windowDurationMins"`
		ResetsAt    int64   `json:"resetsAt"`
	}
	type limit struct {
		ID        string  `json:"limitId"`
		Name      string  `json:"limitName"`
		Primary   *window `json:"primary"`
		Secondary *window `json:"secondary"`
		Plan      string  `json:"planType"`
	}
	var result struct {
		Limits limit            `json:"rateLimits"`
		ByID   map[string]limit `json:"rateLimitsByLimitId"`
	}
	if err := json.Unmarshal(data, &result); err != nil {
		return "", nil, errors.New("Codex sent an answer this bridge does not understand")
	}
	all := []limit{result.Limits}
	ids := make([]string, 0, len(result.ByID))
	for id := range result.ByID {
		if id != result.Limits.ID {
			ids = append(ids, id)
		}
	}
	sort.Strings(ids)
	for _, id := range ids {
		all = append(all, result.ByID[id])
	}
	var groups []UsageLimitGroup
	for i, l := range all {
		group := UsageLimitGroup{Name: l.Name}
		if group.Name == "" && i > 0 {
			group.Name = l.ID
		}
		for slot, w := range map[string]*window{"primary": l.Primary, "secondary": l.Secondary} {
			if w == nil {
				continue
			}
			item := UsageLimit{ID: l.ID + "-" + slot, WindowMinutes: w.Minutes, UsedPercent: clampPercent(w.UsedPercent)}
			if w.ResetsAt > 0 {
				item.ResetsAt = time.Unix(w.ResetsAt, 0).UTC().Format(time.RFC3339)
			}
			group.Limits = append(group.Limits, item)
		}
		if len(group.Limits) > 0 {
			sortLimits(group.Limits)
			groups = append(groups, group)
		}
	}
	return result.Limits.Plan, groups, nil
}

// --- Claude Code: stream-json `get_usage` control request --------------------

func readClaudeLimits(ctx context.Context, spec agentAllowSpec, resolved resolvedAgentBinary) (string, []UsageLimitGroup, error) {
	// No settings, MCP servers or saved session: this must not run the user's
	// hooks or leave an empty conversation behind.
	cmd := agentCommand(ctx, resolved, []string{
		"-p", "--output-format", "stream-json", "--input-format", "stream-json", "--verbose",
		"--setting-sources", "", "--strict-mcp-config", "--no-session-persistence",
	}, spec.forcedEnv)
	request := map[string]any{
		"type": "control_request", "request_id": "usage", "request": map[string]any{"subtype": "get_usage"},
	}
	var plan string
	var groups []UsageLimitGroup
	err := askAgent(ctx, cmd, []any{request}, func(line []byte) (bool, error) {
		var reply struct {
			Type     string `json:"type"`
			Response struct {
				Subtype  string          `json:"subtype"`
				Error    string          `json:"error"`
				Response json.RawMessage `json:"response"`
			} `json:"response"`
		}
		if json.Unmarshal(line, &reply) != nil || reply.Type != "control_response" {
			return false, nil
		}
		if reply.Response.Subtype != "success" {
			return true, errors.New("this Claude Code version cannot report usage; update it and try again")
		}
		var err error
		plan, groups, err = parseClaudeUsage(reply.Response.Response)
		return true, err
	})
	return plan, groups, err
}

func parseClaudeUsage(data []byte) (string, []UsageLimitGroup, error) {
	type window struct {
		Utilization *float64 `json:"utilization"`
		ResetsAt    string   `json:"resets_at"`
	}
	var reply struct {
		Plan      string `json:"subscription_type"`
		Available bool   `json:"rate_limits_available"`
		Limits    *struct {
			FiveHour *window `json:"five_hour"`
			SevenDay *window `json:"seven_day"`
			Opus     *window `json:"seven_day_opus"`
			Sonnet   *window `json:"seven_day_sonnet"`
			Scoped   []struct {
				Name string `json:"display_name"`
				window
			} `json:"model_scoped"`
		} `json:"rate_limits"`
	}
	if err := json.Unmarshal(data, &reply); err != nil {
		return "", nil, errors.New("Claude Code sent an answer this bridge does not understand")
	}
	if !reply.Available || reply.Limits == nil {
		return reply.Plan, nil, errNoPlanLimits
	}
	var groups []UsageLimitGroup
	add := func(name, id string, minutes int, w *window) {
		if w == nil || w.Utilization == nil {
			return
		}
		item := UsageLimit{ID: id, WindowMinutes: minutes, UsedPercent: clampPercent(*w.Utilization), ResetsAt: w.ResetsAt}
		for i := range groups {
			if groups[i].Name == name {
				groups[i].Limits = append(groups[i].Limits, item)
				return
			}
		}
		groups = append(groups, UsageLimitGroup{Name: name, Limits: []UsageLimit{item}})
	}
	l := reply.Limits
	add("", "five_hour", 300, l.FiveHour)
	add("", "seven_day", 10080, l.SevenDay)
	for _, s := range l.Scoped {
		w := s.window
		add(s.Name, "seven_day_"+strings.ToLower(s.Name), 10080, &w)
	}
	if len(l.Scoped) == 0 {
		add("Opus", "seven_day_opus", 10080, l.Opus)
		add("Sonnet", "seven_day_sonnet", 10080, l.Sonnet)
	}
	return reply.Plan, groups, nil
}

// sortLimits puts the shortest window first.
func sortLimits(limits []UsageLimit) {
	sort.SliceStable(limits, func(a, b int) bool { return limits[a].WindowMinutes < limits[b].WindowMinutes })
}

func clampPercent(v float64) float64 {
	return min(100, max(0, v))
}

func firstLine(s string) string {
	s, _, _ = strings.Cut(strings.TrimSpace(s), "\n")
	if len(s) > 200 {
		s = s[:200]
	}
	return s
}
