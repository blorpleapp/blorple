package main

import (
	"bufio"
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"hash/fnv"
	"io"
	"io/fs"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"sync"
	"time"

	"github.com/klauspost/compress/zstd"
)

// Token counts by model come from the session logs each agent keeps on this
// device. Only token counts, model names and times are kept; prompts, replies
// and code are never stored or sent.

const (
	usageHistoryDays  = 30
	usageMaxLineBytes = 16 * 1024 * 1024
	usageScanWorkers  = 4
	// v changes when a parser changes, so old cached counts are dropped.
	usageCacheVersion = 1
)

// UsageDay is what one model used on one day. Input excludes cached tokens and
// Output includes reasoning, for every agent.
type UsageDay struct {
	Agent      string `json:"agent"`
	Model      string `json:"model"`
	Day        string `json:"day"`
	Input      int64  `json:"input"`
	Output     int64  `json:"output"`
	CacheRead  int64  `json:"cacheRead"`
	CacheWrite int64  `json:"cacheWrite"`
}

type UsageTokensReport struct {
	CheckedAt time.Time  `json:"checkedAt"`
	Today     string     `json:"today"`
	Days      []UsageDay `json:"days"`
	// Errors maps an agent ID to why its history could not be read.
	Errors map[string]string `json:"errors,omitempty"`
}

// usageRecord is one model reply. Key identifies it across files, because
// agents copy earlier replies into the log of a resumed or forked session.
type usageRecord struct {
	Key   uint64 `json:"k"`
	Time  int64  `json:"t"`
	Model string `json:"m"`
	In    int64  `json:"i,omitempty"`
	Out   int64  `json:"o,omitempty"`
	Read  int64  `json:"r,omitempty"`
	Write int64  `json:"w,omitempty"`
}

func (r usageRecord) total() int64 { return r.In + r.Out + r.Read + r.Write }

// usageFile is what is known about one log: how far it was read, and what a
// parser must remember to go on from there.
type usageFile struct {
	Size    int64         `json:"size"`
	ModTime int64         `json:"mod"`
	Offset  int64         `json:"offset"`
	State   codexState    `json:"state,omitempty"`
	Records []usageRecord `json:"records,omitempty"`
}

type usageScanner struct {
	mu     sync.Mutex
	path   string
	loaded bool
	files  map[string]*usageFile
}

type usageSource struct {
	agent string
	root  string
	match func(rel string) bool
	parse func(line []byte, st *codexState) (usageRecord, bool)
	// whole files hold one JSON document instead of one record per line.
	whole func(rel string) bool
}

func hasExt(exts ...string) func(string) bool {
	return func(rel string) bool {
		for _, e := range exts {
			if strings.HasSuffix(rel, e) {
				return true
			}
		}
		return false
	}
}

func usageSources(homes []string) []usageSource {
	never := func(string) bool { return false }
	var out []usageSource
	for i, home := range homes {
		claude, codex := filepath.Join(home, ".claude"), filepath.Join(home, ".codex")
		if i == 0 {
			if v := strings.TrimSpace(os.Getenv("CLAUDE_CONFIG_DIR")); v != "" {
				claude = v
			}
			if v := strings.TrimSpace(os.Getenv("CODEX_HOME")); v != "" {
				codex = v
			}
		}
		inChats := func(rel string) bool {
			return strings.Contains("/"+rel, "/chats/") && hasExt(".jsonl", ".json")(rel)
		}
		out = append(out,
			usageSource{"claude", filepath.Join(claude, "projects"), hasExt(".jsonl"), parseClaudeLine, never},
			usageSource{"codex", filepath.Join(codex, "sessions"), hasExt(".jsonl", ".jsonl.zst"), parseCodexLine, never},
			usageSource{"codex", filepath.Join(codex, "archived_sessions"), hasExt(".jsonl", ".jsonl.zst"), parseCodexLine, never},
			usageSource{"gemini", filepath.Join(home, ".gemini", "tmp"), inChats, parseGeminiLine, hasExt(".json")},
			usageSource{"qwen", filepath.Join(home, ".qwen", "projects"), inChats, parseQwenLine, never},
			usageSource{"pi", filepath.Join(home, ".pi", "agent", "sessions"), hasExt(".jsonl"), parsePiLine, never},
		)
	}
	return out
}

// UsageTokens totals the last 30 days by agent, model and day. utcOffset is the
// phone's, so days start at the user's midnight.
func (m *AgentManager) UsageTokens(utcOffset time.Duration) UsageTokensReport {
	now := time.Now().UTC()
	local := now.Add(utcOffset)
	firstDay := local.Truncate(24*time.Hour).AddDate(0, 0, -(usageHistoryDays - 1))
	since := firstDay.Add(-utcOffset)

	home, _ := os.UserHomeDir()
	homes := []string{home}
	if _, rootfs := m.detectProotDistro(); rootfs != "" {
		homes = append(homes, filepath.Join(rootfs, "root"))
	}
	report := UsageTokensReport{
		CheckedAt: now,
		Today:     local.Format(time.DateOnly),
		Days:      []UsageDay{},
		Errors:    map[string]string{},
	}

	type openCodeResult struct {
		records []usageRecord
		err     error
	}
	openCode := make(chan openCodeResult, 1)
	go func() {
		records, err := m.openCodeUsage(since)
		openCode <- openCodeResult{records, err}
	}()
	byAgent := m.usage.scan(usageSources(homes), since)
	oc := <-openCode
	byAgent["opencode"] = oc.records
	if oc.err != nil {
		report.Errors["opencode"] = oc.err.Error()
	}

	type bucket struct{ agent, model, day string }
	sums := map[bucket]*UsageDay{}
	for agent, records := range byAgent {
		for _, r := range records {
			if r.Time < since.Unix() || r.total() == 0 {
				continue
			}
			day := time.Unix(r.Time, 0).UTC().Add(utcOffset).Format(time.DateOnly)
			key := bucket{agent, r.Model, day}
			sum := sums[key]
			if sum == nil {
				sum = &UsageDay{Agent: agent, Model: r.Model, Day: day}
				sums[key] = sum
			}
			sum.Input += r.In
			sum.Output += r.Out
			sum.CacheRead += r.Read
			sum.CacheWrite += r.Write
		}
	}
	for _, d := range sums {
		report.Days = append(report.Days, *d)
	}
	sort.Slice(report.Days, func(a, b int) bool {
		x, y := report.Days[a], report.Days[b]
		if x.Day != y.Day {
			return x.Day < y.Day
		}
		if x.Agent != y.Agent {
			return x.Agent < y.Agent
		}
		return x.Model < y.Model
	})
	return report
}

// scan reads what changed since the last scan and returns each agent's replies,
// every one counted once.
func (s *usageScanner) scan(sources []usageSource, since time.Time) map[string][]usageRecord {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.load()

	type job struct {
		src  usageSource
		path string
		rel  string
		info fs.FileInfo
	}
	var jobs []job
	for _, src := range sources {
		_ = filepath.WalkDir(src.root, func(path string, d fs.DirEntry, err error) error {
			if err != nil || d.IsDir() {
				return nil
			}
			rel, relErr := filepath.Rel(src.root, path)
			if relErr != nil {
				return nil
			}
			rel = filepath.ToSlash(rel)
			if !src.match(rel) {
				return nil
			}
			info, err := d.Info()
			if err != nil || !info.Mode().IsRegular() || info.ModTime().Before(since) {
				return nil
			}
			jobs = append(jobs, job{src, path, rel, info})
			return nil
		})
	}

	next := make([]*usageFile, len(jobs))
	changed := len(jobs) != len(s.files)
	var wg sync.WaitGroup
	var changedMu sync.Mutex
	queue := make(chan int)
	for range usageScanWorkers {
		wg.Add(1)
		go func() {
			defer wg.Done()
			for i := range queue {
				j := jobs[i]
				old := s.files[j.path]
				if old != nil && old.Size == j.info.Size() && old.ModTime == j.info.ModTime().UnixNano() {
					next[i] = old
					continue
				}
				next[i] = readUsageFile(j.src, j.path, j.rel, j.info, old)
				changedMu.Lock()
				changed = true
				changedMu.Unlock()
			}
		}()
	}
	for i := range jobs {
		queue <- i
	}
	close(queue)
	wg.Wait()

	s.files = make(map[string]*usageFile, len(jobs))
	out := map[string][]usageRecord{}
	index := map[string]map[uint64]int{}
	for i, j := range jobs {
		s.files[j.path] = next[i]
		seen := index[j.src.agent]
		if seen == nil {
			seen = map[uint64]int{}
			index[j.src.agent] = seen
		}
		for _, r := range next[i].Records {
			list := out[j.src.agent]
			if at, dup := seen[r.Key]; dup {
				// The same reply is logged again as it grows; keep the fullest.
				if r.total() > list[at].total() {
					list[at] = r
				}
				continue
			}
			seen[r.Key] = len(list)
			out[j.src.agent] = append(list, r)
		}
	}
	if changed {
		s.save()
	}
	return out
}

func (s *usageScanner) load() {
	if s.loaded {
		return
	}
	s.loaded = true
	s.files = map[string]*usageFile{}
	data, err := os.ReadFile(s.path)
	if err != nil {
		return
	}
	var saved struct {
		Version int                   `json:"version"`
		Files   map[string]*usageFile `json:"files"`
	}
	if json.Unmarshal(data, &saved) == nil && saved.Version == usageCacheVersion && saved.Files != nil {
		for path, f := range saved.Files {
			if f != nil {
				s.files[path] = f
			}
		}
	}
}

// save keeps the counts so a restarted bridge does not read every log again.
// Losing the file only costs that time, so errors are ignored.
func (s *usageScanner) save() {
	data, err := json.Marshal(map[string]any{"version": usageCacheVersion, "files": s.files})
	if err != nil || os.MkdirAll(filepath.Dir(s.path), 0o700) != nil {
		return
	}
	tmp := s.path + ".tmp"
	if os.WriteFile(tmp, data, 0o600) == nil {
		_ = os.Rename(tmp, s.path)
	}
}

// readUsageFile reads path, going on from where old stopped when the log only
// grew. A file that cannot be read keeps what was known about it.
func readUsageFile(src usageSource, path, rel string, info fs.FileInfo, old *usageFile) *usageFile {
	next := &usageFile{Size: info.Size(), ModTime: info.ModTime().UnixNano()}
	f, err := os.Open(path)
	if err != nil {
		if old != nil {
			return old
		}
		return &usageFile{}
	}
	defer f.Close()

	if src.whole(rel) {
		data, err := io.ReadAll(io.LimitReader(f, 4*usageMaxLineBytes))
		var doc struct {
			Messages []json.RawMessage `json:"messages"`
		}
		if err == nil && json.Unmarshal(data, &doc) == nil {
			for _, raw := range doc.Messages {
				if r, ok := src.parse(raw, &next.State); ok {
					next.add(r)
				}
			}
		}
		return next
	}

	var in io.Reader = f
	if strings.HasSuffix(rel, ".zst") {
		z, err := zstd.NewReader(f, zstd.WithDecoderConcurrency(1))
		if err != nil {
			return next
		}
		defer z.Close()
		in = z
	} else if old != nil && old.Offset > 0 && old.Offset <= info.Size() {
		if _, err := f.Seek(old.Offset, io.SeekStart); err == nil {
			next.Offset, next.State = old.Offset, old.State
			next.Records = append([]usageRecord(nil), old.Records...)
		}
	}
	reader := bufio.NewReaderSize(in, 256*1024)
	var long []byte
	for {
		chunk, err := reader.ReadSlice('\n')
		size := int64(len(chunk))
		if errors.Is(err, bufio.ErrBufferFull) {
			// Too long for the buffer: collect it, or skip it past the cap.
			long = append(long[:0], chunk...)
			for errors.Is(err, bufio.ErrBufferFull) {
				chunk, err = reader.ReadSlice('\n')
				size += int64(len(chunk))
				if size <= usageMaxLineBytes {
					long = append(long, chunk...)
				}
			}
			chunk = long
		}
		if err != nil {
			// A last line without its end is still being written.
			return next
		}
		next.Offset += size
		if size > usageMaxLineBytes {
			continue
		}
		if r, ok := src.parse(chunk, &next.State); ok {
			next.add(r)
		}
	}
}

// add merges a reply logged several times in a row, which is the usual case.
func (f *usageFile) add(r usageRecord) {
	for i := len(f.Records) - 1; i >= 0 && i >= len(f.Records)-8; i-- {
		if f.Records[i].Key == r.Key {
			if r.total() > f.Records[i].total() {
				f.Records[i] = r
			}
			return
		}
	}
	f.Records = append(f.Records, r)
}

func usageKey(parts ...string) uint64 {
	h := fnv.New64a()
	for _, p := range parts {
		_, _ = h.Write([]byte(p))
		_, _ = h.Write([]byte{0})
	}
	return h.Sum64()
}

func parseLogTime(s string) (time.Time, bool) {
	t, err := time.Parse(time.RFC3339Nano, s)
	return t, err == nil
}

// --- One parser per agent ---------------------------------------------------

func parseClaudeLine(line []byte, _ *codexState) (usageRecord, bool) {
	if !bytes.Contains(line, []byte(`"usage"`)) || !bytes.Contains(line, []byte(`"assistant"`)) {
		return usageRecord{}, false
	}
	var rec struct {
		Type      string `json:"type"`
		Timestamp string `json:"timestamp"`
		RequestID string `json:"requestId"`
		UUID      string `json:"uuid"`
		Message   struct {
			ID    string `json:"id"`
			Model string `json:"model"`
			Usage *struct {
				Input  int64 `json:"input_tokens"`
				Output int64 `json:"output_tokens"`
				Read   int64 `json:"cache_read_input_tokens"`
				Write  int64 `json:"cache_creation_input_tokens"`
			} `json:"usage"`
		} `json:"message"`
	}
	if json.Unmarshal(line, &rec) != nil || rec.Type != "assistant" || rec.Message.Usage == nil ||
		rec.Message.Model == "" || rec.Message.Model == "<synthetic>" {
		return usageRecord{}, false
	}
	at, ok := parseLogTime(rec.Timestamp)
	if !ok {
		return usageRecord{}, false
	}
	key := usageKey(rec.Message.ID, rec.RequestID)
	if rec.Message.ID == "" {
		key = usageKey(rec.UUID)
	}
	u := rec.Message.Usage
	return usageRecord{key, at.Unix(), rec.Message.Model, u.Input, u.Output, u.Read, u.Write}, true
}

// codexState is what Codex says once and later lines rely on.
type codexState struct {
	Session string `json:"session,omitempty"`
	Model   string `json:"model,omitempty"`
	// Ledger is set once the log has per-request records, which replace the
	// older running totals.
	Ledger bool   `json:"ledger,omitempty"`
	Last   string `json:"last,omitempty"`
	// A fork starts with a fast copy of its parent's log. ForkAt is the time of
	// the last copied line, in milliseconds.
	ForkAt int64 `json:"forkAt,omitempty"`
}

const codexForkCopyGap = 1000 // milliseconds

type codexTokens struct {
	Input  int64 `json:"input_tokens"`
	Cached int64 `json:"cached_input_tokens"`
	Write  int64 `json:"cache_write_input_tokens"`
	Output int64 `json:"output_tokens"`
}

func (t codexTokens) record(key uint64, at time.Time, model string) usageRecord {
	if model == "" {
		model = "unknown"
	}
	return usageRecord{key, at.Unix(), model, max(0, t.Input-t.Cached-t.Write), t.Output, t.Cached, t.Write}
}

func parseCodexLine(line []byte, st *codexState) (usageRecord, bool) {
	none := usageRecord{}
	if !bytes.Contains(line, []byte(`"token_count"`)) && !bytes.Contains(line, []byte(`"token_usage_record"`)) &&
		!bytes.Contains(line, []byte(`"turn_context"`)) && !bytes.Contains(line, []byte(`"session_meta"`)) {
		return none, false
	}
	var rec struct {
		Type      string `json:"type"`
		Timestamp string `json:"timestamp"`
		Payload   struct {
			Type       string       `json:"type"`
			ID         string       `json:"id"`
			Model      string       `json:"model"`
			ForkedFrom string       `json:"forked_from_id"`
			ResponseID string       `json:"response_id"`
			Usage      *codexTokens `json:"usage"`
			Info       *struct {
				Last  *codexTokens    `json:"last_token_usage"`
				Total json.RawMessage `json:"total_token_usage"`
			} `json:"info"`
		} `json:"payload"`
	}
	if json.Unmarshal(line, &rec) != nil {
		return none, false
	}
	at, ok := parseLogTime(rec.Timestamp)
	if !ok {
		return none, false
	}
	p := rec.Payload
	switch {
	case rec.Type == "session_meta":
		if st.Session == "" {
			st.Session = p.ID
			if p.ForkedFrom != "" {
				st.ForkAt = at.UnixMilli()
			}
		}
	case rec.Type == "turn_context":
		if p.Model != "" {
			st.Model = p.Model
		}
	case rec.Type == "token_usage_record" && p.Usage != nil && p.ResponseID != "":
		st.Ledger = true
		return p.Usage.record(usageKey(p.ResponseID), at, st.Model), true
	case p.Type == "token_count" && p.Info != nil && p.Info.Last != nil && !st.Ledger:
		if st.ForkAt > 0 {
			if at.UnixMilli()-st.ForkAt < codexForkCopyGap {
				st.ForkAt = at.UnixMilli()
				return none, false
			}
			st.ForkAt = 0
		}
		// The same totals are sent again when only the plan limits changed.
		total := string(p.Info.Total)
		if total == st.Last {
			return none, false
		}
		st.Last = total
		return p.Info.Last.record(usageKey(st.Session, rec.Timestamp, total), at, st.Model), true
	}
	return none, false
}

func parseGeminiLine(line []byte, _ *codexState) (usageRecord, bool) {
	if !bytes.Contains(line, []byte(`"tokens"`)) {
		return usageRecord{}, false
	}
	var rec struct {
		ID        string `json:"id"`
		Timestamp string `json:"timestamp"`
		Model     string `json:"model"`
		Tokens    *struct {
			Input  int64 `json:"input"`
			Cached int64 `json:"cached"`
			Total  int64 `json:"total"`
		} `json:"tokens"`
	}
	if json.Unmarshal(line, &rec) != nil || rec.Tokens == nil || rec.Model == "" || rec.ID == "" {
		return usageRecord{}, false
	}
	at, ok := parseLogTime(rec.Timestamp)
	if !ok {
		return usageRecord{}, false
	}
	t := rec.Tokens
	return usageRecord{usageKey(rec.ID), at.Unix(), rec.Model,
		max(0, t.Input-t.Cached), max(0, t.Total-t.Input), t.Cached, 0}, true
}

func parseQwenLine(line []byte, _ *codexState) (usageRecord, bool) {
	if !bytes.Contains(line, []byte(`"usageMetadata"`)) {
		return usageRecord{}, false
	}
	var rec struct {
		UUID      string `json:"uuid"`
		Timestamp string `json:"timestamp"`
		Type      string `json:"type"`
		Model     string `json:"model"`
		Usage     *struct {
			Prompt int64 `json:"promptTokenCount"`
			Cached int64 `json:"cachedContentTokenCount"`
			Total  int64 `json:"totalTokenCount"`
		} `json:"usageMetadata"`
	}
	if json.Unmarshal(line, &rec) != nil || rec.Usage == nil || rec.Type != "assistant" || rec.Model == "" {
		return usageRecord{}, false
	}
	at, ok := parseLogTime(rec.Timestamp)
	if !ok {
		return usageRecord{}, false
	}
	u := rec.Usage
	return usageRecord{usageKey(rec.UUID), at.Unix(), rec.Model,
		max(0, u.Prompt-u.Cached), max(0, u.Total-u.Prompt), u.Cached, 0}, true
}

func parsePiLine(line []byte, _ *codexState) (usageRecord, bool) {
	if !bytes.Contains(line, []byte(`"usage"`)) {
		return usageRecord{}, false
	}
	var rec struct {
		Type      string `json:"type"`
		ID        string `json:"id"`
		Timestamp string `json:"timestamp"`
		Message   struct {
			Role  string `json:"role"`
			Model string `json:"model"`
			Usage *struct {
				Input  int64 `json:"input"`
				Output int64 `json:"output"`
				Read   int64 `json:"cacheRead"`
				Write  int64 `json:"cacheWrite"`
			} `json:"usage"`
		} `json:"message"`
	}
	if json.Unmarshal(line, &rec) != nil || rec.Type != "message" || rec.Message.Role != "assistant" ||
		rec.Message.Usage == nil || rec.Message.Model == "" {
		return usageRecord{}, false
	}
	at, ok := parseLogTime(rec.Timestamp)
	if !ok {
		return usageRecord{}, false
	}
	u := rec.Message.Usage
	return usageRecord{usageKey(rec.ID, rec.Timestamp), at.Unix(), rec.Message.Model, u.Input, u.Output, u.Read, u.Write}, true
}

// --- OpenCode: asked through its own `opencode db` command --------------------

// openCodeUsage reads OpenCode's message tables. Newer versions copy old
// messages into session_message under the same ID, so message only adds the
// ones missing there.
func (m *AgentManager) openCodeUsage(since time.Time) ([]usageRecord, error) {
	spec, ok := m.lookupSpec("opencode")
	if !ok {
		return nil, nil
	}
	resolved := m.resolveAgentBinary(spec)
	if !resolved.found || !resolved.runnable {
		return nil, nil
	}
	run := func(query string) ([]byte, error) {
		ctx, cancel := context.WithTimeout(context.Background(), usageLimitsTimeout)
		defer cancel()
		cmd := agentCommand(ctx, resolved, []string{"db", query, "--format", "json"}, nil)
		var stdout, stderr bytes.Buffer
		cmd.Stdout, cmd.Stderr = &stdout, &stderr
		if err := cmd.Run(); err != nil && stdout.Len() == 0 {
			return nil, errors.New(firstLine(stderr.String()))
		}
		return stdout.Bytes(), nil
	}
	const fields = `id, time_created AS t, %s AS model,
json_extract(data,'$.tokens.input') AS i,
coalesce(json_extract(data,'$.tokens.output'),0) + coalesce(json_extract(data,'$.tokens.reasoning'),0) AS o,
json_extract(data,'$.tokens.cache.read') AS r, json_extract(data,'$.tokens.cache.write') AS w`
	newer := fmt.Sprintf("SELECT "+fields+" FROM session_message WHERE type = 'assistant' AND time_created >= %d AND json_extract(data,'$.tokens') IS NOT NULL",
		`json_extract(data,'$.model.id')`, since.UnixMilli())
	older := fmt.Sprintf("SELECT "+fields+" FROM message WHERE json_extract(data,'$.role') = 'assistant' AND time_created >= %d",
		`json_extract(data,'$.modelID')`, since.UnixMilli())
	seen := map[string]struct{}{}
	var out []usageRecord
	var failed error
	answered := false
	for _, query := range []string{newer, older} {
		data, err := run(strings.ReplaceAll(query, "\n", " "))
		if err == nil {
			var rows []openCodeRow
			if err = json.Unmarshal(bytes.TrimSpace(data), &rows); err == nil {
				answered = true
				for _, row := range rows {
					if _, dup := seen[row.ID]; dup || row.Model == "" {
						continue
					}
					seen[row.ID] = struct{}{}
					out = append(out, usageRecord{0, row.Time / 1000, row.Model, row.In, row.Out, row.Read, row.Write})
				}
			}
		}
		if err != nil {
			failed = err
		}
	}
	// One of the two tables is missing in some versions; both missing means
	// this OpenCode cannot be asked.
	if !answered && failed != nil {
		return nil, errors.New("this OpenCode version cannot report usage; update it and try again")
	}
	return out, nil
}

type openCodeRow struct {
	ID    string `json:"id"`
	Time  int64  `json:"t"`
	Model string `json:"model"`
	In    int64  `json:"i"`
	Out   int64  `json:"o"`
	Read  int64  `json:"r"`
	Write int64  `json:"w"`
}
