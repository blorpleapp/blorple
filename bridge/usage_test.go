package main

import (
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"runtime"
	"testing"
	"time"

	"github.com/klauspost/compress/zstd"
)

func TestParseAntigravityUsage(t *testing.T) {
	groups, err := parseAntigravityUsage([]byte(`{"command":{"name":"usage","data":{"groups":[
{"name":"Gemini Models","description":"Models within this group: Neon, Carbon","buckets":[
{"id":"w","window":"weekly","remaining_fraction":0.25,"reset_time":"2026-12-29T12:00:00Z"},
{"id":"s","window":"5h","remaining_fraction":1},
{"id":"gone","window":"5h"}]}]}}}`))
	if err != nil || len(groups) != 1 {
		t.Fatalf("groups=%v err=%v", groups, err)
	}
	g := groups[0]
	if len(g.Models) != 2 || g.Models[1] != "Carbon" {
		t.Fatalf("models = %v", g.Models)
	}
	// Shortest window first, and a bucket with no number is left out.
	if len(g.Limits) != 2 || g.Limits[0].ID != "s" || g.Limits[1].UsedPercent != 75 {
		t.Fatalf("limits = %+v", g.Limits)
	}
	if _, err := parseAntigravityUsage([]byte("unknown command")); err == nil {
		t.Fatal("text from an old version must be an error, not zero usage")
	}
}

func TestParseCodexLimits(t *testing.T) {
	plan, groups, err := parseCodexLimits([]byte(`{"rateLimits":{"limitId":"codex","planType":"plus",
"primary":{"usedPercent":14,"windowDurationMins":300,"resetsAt":1788947215},
"secondary":{"usedPercent":25,"windowDurationMins":10080,"resetsAt":1789447525}},
"rateLimitsByLimitId":{"codex":{"limitId":"codex"},"spark":{"limitId":"spark","limitName":"Spark",
"primary":{"usedPercent":120,"windowDurationMins":300}}}}`))
	if err != nil || plan != "plus" || len(groups) != 2 {
		t.Fatalf("plan=%q groups=%+v err=%v", plan, groups, err)
	}
	if groups[0].Limits[0].WindowMinutes != 300 || groups[0].Limits[0].ResetsAt != "2026-09-09T09:46:55Z" {
		t.Fatalf("main limits = %+v", groups[0].Limits)
	}
	if groups[1].Name != "Spark" || groups[1].Limits[0].UsedPercent != 100 {
		t.Fatalf("named limit = %+v", groups[1])
	}
}

func TestParseClaudeUsage(t *testing.T) {
	plan, groups, err := parseClaudeUsage([]byte(`{"subscription_type":"max","rate_limits_available":true,"rate_limits":{
"five_hour":{"utilization":10,"resets_at":"2026-12-22T16:50:00+00:00"},"seven_day":{"utilization":34},
"seven_day_opus":null,"model_scoped":[{"display_name":"Fable","utilization":80,"resets_at":"2026-12-28T08:00:00+00:00"}]}}`))
	if err != nil || plan != "max" || len(groups) != 2 || len(groups[0].Limits) != 2 {
		t.Fatalf("plan=%q groups=%+v err=%v", plan, groups, err)
	}
	if groups[1].Name != "Fable" || groups[1].Limits[0].UsedPercent != 80 {
		t.Fatalf("model limit = %+v", groups[1])
	}
	if _, _, err := parseClaudeUsage([]byte(`{"rate_limits_available":false}`)); !errors.Is(err, errNoPlanLimits) {
		t.Fatalf("an API key has no plan limits, got %v", err)
	}
}

func writeLog(t *testing.T, path, body string) {
	t.Helper()
	if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(path, []byte(body), 0o644); err != nil {
		t.Fatal(err)
	}
}

func appendLog(t *testing.T, path, body string) {
	t.Helper()
	f, err := os.OpenFile(path, os.O_APPEND|os.O_WRONLY, 0)
	if err != nil {
		t.Fatal(err)
	}
	defer f.Close()
	if _, err := f.WriteString(body); err != nil {
		t.Fatal(err)
	}
}

func scanTotal(records []usageRecord) (sum usageRecord) {
	for _, r := range records {
		sum.In += r.In
		sum.Out += r.Out
		sum.Read += r.Read
		sum.Write += r.Write
	}
	return sum
}

const claudeLine = `{"type":"assistant","timestamp":"2026-12-22T10:00:00.000Z","requestId":"r1","message":{"id":"m1","model":"claude-opus-5-6","usage":{"input_tokens":2,"output_tokens":5,"cache_read_input_tokens":100,"cache_creation_input_tokens":10}}}` + "\n"

func TestUsageScanCountsEachClaudeReplyOnceAndFollowsGrowth(t *testing.T) {
	home := t.TempDir()
	t.Setenv("CLAUDE_CONFIG_DIR", "")
	t.Setenv("CODEX_HOME", "")
	log := filepath.Join(home, ".claude", "projects", "p", "a.jsonl")
	grown := `{"type":"assistant","timestamp":"2026-12-22T10:00:01.000Z","requestId":"r1","message":{"id":"m1","model":"claude-opus-5-6","usage":{"input_tokens":2,"output_tokens":50,"cache_read_input_tokens":100,"cache_creation_input_tokens":10}}}` + "\n"
	writeLog(t, log, claudeLine+grown)
	// A resumed session copies the reply into a second file.
	writeLog(t, filepath.Join(home, ".claude", "projects", "p", "sub", "b.jsonl"), claudeLine)

	cache := filepath.Join(home, "cfg", "usage-cache.json")
	s := &usageScanner{path: cache}
	since := time.Unix(0, 0)
	got := scanTotal(s.scan(usageSources([]string{home}), since)["claude"])
	if got.In != 2 || got.Out != 50 || got.Read != 100 || got.Write != 10 {
		t.Fatalf("first scan = %+v", got)
	}

	// A half-written line counts only once it is finished. The scanner is new,
	// so this also proves the saved counts are used.
	next := `{"type":"assistant","timestamp":"2026-12-22T11:00:00Z","requestId":"r2","message":{"id":"m2","model":"claude-haiku-5-5","usage":{"input_tokens":1,"output_tokens":1}}}`
	appendLog(t, log, next[:60])
	s = &usageScanner{path: cache}
	if got := scanTotal(s.scan(usageSources([]string{home}), since)["claude"]); got.Out != 50 {
		t.Fatalf("half line = %+v", got)
	}
	appendLog(t, log, next[60:]+"\n")
	if got := scanTotal(s.scan(usageSources([]string{home}), since)["claude"]); got.Out != 51 || got.In != 3 {
		t.Fatalf("after growth = %+v", got)
	}
}

func TestUsageScanReadsCompressedCodexLogs(t *testing.T) {
	home := t.TempDir()
	t.Setenv("CODEX_HOME", "")
	body := `{"timestamp":"2026-12-20T10:00:00Z","type":"session_meta","payload":{"id":"s1"}}
{"timestamp":"2026-12-20T10:00:01Z","type":"turn_context","payload":{"model":"gpt-5.6-terra"}}
{"timestamp":"2026-12-20T10:00:05Z","type":"token_usage_record","payload":{"response_id":"resp1","usage":{"input_tokens":100,"cached_input_tokens":60,"output_tokens":9,"reasoning_output_tokens":4}}}
{"timestamp":"2026-12-20T10:00:06Z","type":"event_msg","payload":{"type":"token_count","info":{"last_token_usage":{"input_tokens":100,"cached_input_tokens":60,"output_tokens":9},"total_token_usage":{"input_tokens":100}}}}
`
	enc, _ := zstd.NewWriter(nil)
	writeLog(t, filepath.Join(home, ".codex", "sessions", "2026", "r.jsonl.zst"), string(enc.EncodeAll([]byte(body), nil)))
	s := &usageScanner{path: filepath.Join(home, "c.json")}
	records := s.scan(usageSources([]string{home}), time.Unix(0, 0))["codex"]
	if len(records) != 1 || records[0].Model != "gpt-5.6-terra" || records[0].In != 40 || records[0].Read != 60 || records[0].Out != 9 {
		t.Fatalf("records = %+v", records)
	}
}

func TestCodexRunningTotalsSkipRepeatsAndForkCopies(t *testing.T) {
	st := &codexState{}
	count := func(at, total string) string {
		return `{"timestamp":"` + at + `","type":"event_msg","payload":{"type":"token_count","info":{"last_token_usage":{"input_tokens":10,"output_tokens":1},"total_token_usage":{"total_tokens":` + total + `}}}}`
	}
	lines := []string{
		`{"timestamp":"2026-12-20T10:00:00.000Z","type":"session_meta","payload":{"id":"child","forked_from_id":"parent"}}`,
		count("2026-12-20T10:00:00.020Z", "11"), // copied from the parent
		count("2026-12-20T10:00:00.050Z", "22"), // copied from the parent
		count("2026-12-20T10:00:09.000Z", "33"),
		count("2026-12-20T10:00:09.500Z", "33"), // only the plan limits changed
	}
	n := 0
	for _, l := range lines {
		if _, ok := parseCodexLine([]byte(l), st); ok {
			n++
		}
	}
	if n != 1 {
		t.Fatalf("counted %d replies, want 1", n)
	}
}

func TestOtherAgentLogLines(t *testing.T) {
	st := &codexState{}
	for name, c := range map[string]struct {
		parse func([]byte, *codexState) (usageRecord, bool)
		line  string
	}{
		"gemini": {parseGeminiLine, `{"id":"a","timestamp":"2026-12-20T10:00:00Z","type":"gemini","model":"m","tokens":{"input":100,"output":5,"cached":40,"thoughts":3,"tool":0,"total":108}}`},
		"qwen":   {parseQwenLine, `{"uuid":"a","timestamp":"2026-12-20T10:00:00Z","type":"assistant","model":"m","usageMetadata":{"promptTokenCount":100,"cachedContentTokenCount":40,"candidatesTokenCount":8,"totalTokenCount":108}}`},
		"pi":     {parsePiLine, `{"type":"message","id":"a","timestamp":"2026-12-20T10:00:00Z","message":{"role":"assistant","model":"m","usage":{"input":60,"output":8,"cacheRead":40,"cacheWrite":0,"totalTokens":108}}}`},
	} {
		r, ok := c.parse([]byte(c.line), st)
		if !ok || r.In != 60 || r.Out != 8 || r.Read != 40 || r.Model != "m" {
			t.Errorf("%s: %+v ok=%v", name, r, ok)
		}
	}
}

func TestUsageEndpointsWithMockAgent(t *testing.T) {
	if runtime.GOOS == "windows" {
		t.Skip("uses a shell script agent")
	}
	home := t.TempDir()
	t.Setenv("HOME", home)
	t.Setenv("CLAUDE_CONFIG_DIR", "")
	now := time.Now().UTC().Format(time.RFC3339)
	writeLog(t, filepath.Join(home, ".pi", "agent", "sessions", "s.jsonl"),
		`{"type":"message","id":"a","timestamp":"`+now+`","message":{"role":"assistant","model":"m","usage":{"input":1,"output":2}}}`+"\n")
	script := filepath.Join(home, "agy.sh")
	if err := os.WriteFile(script, []byte("#!/bin/sh\necho '{\"command\":{\"data\":{\"groups\":[{\"name\":\"G\",\"buckets\":[{\"id\":\"w\",\"window\":\"weekly\",\"remaining_fraction\":0.5}]}]}}}'\n"), 0o755); err != nil {
		t.Fatal(err)
	}
	bridge := NewBridgeServerWithConfigDir("tok", t.TempDir(), t.TempDir(), "linux", false, false, 2, 2)
	defer bridge.Close()
	missing := agentAllowSpec{binary: "blorple-no-such-agent"}
	overrides := map[string]agentAllowSpec{}
	for _, s := range allowedAgentSpecs {
		m := missing
		m.id, m.name = s.id, s.name
		overrides[s.id] = m
	}
	overrides["agy"] = agentAllowSpec{id: "agy", name: "Antigravity", binary: script, statusArgs: []string{"login"}}
	bridge.agents.testSpecOverride = overrides
	ts := httptest.NewServer(bridge.Handler())
	defer ts.Close()

	if resp, err := http.Get(ts.URL + "/v1/usage/limits"); err != nil || resp.StatusCode != http.StatusUnauthorized {
		t.Fatalf("usage must need the token: %v %v", resp, err)
	}
	var limits UsageLimitsReport
	resp := doAuthReq(t, http.MethodGet, ts.URL+"/v1/usage/limits", "tok", nil)
	_ = json.NewDecoder(resp.Body).Decode(&limits)
	_ = resp.Body.Close()
	// Agents that are not installed are left out.
	if len(limits.Agents) != 1 || limits.Agents[0].State != "ok" || limits.Agents[0].Groups[0].Limits[0].UsedPercent != 50 {
		t.Fatalf("limits = %+v", limits)
	}
	var tokens UsageTokensReport
	resp = doAuthReq(t, http.MethodGet, ts.URL+"/v1/usage/tokens?utcOffsetMinutes=60", "tok", nil)
	_ = json.NewDecoder(resp.Body).Decode(&tokens)
	_ = resp.Body.Close()
	if len(tokens.Days) != 1 || tokens.Days[0].Agent != "pi" || tokens.Days[0].Output != 2 || tokens.Days[0].Day != tokens.Today {
		t.Fatalf("tokens = %+v", tokens)
	}
}
