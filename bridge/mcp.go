package main

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"runtime"
	"sort"
	"strings"
	"sync"
	"time"
)

// Local MCP servers speak JSON-RPC over stdin and stdout. The app speaks MCP
// over HTTP, so the bridge starts the server and carries messages between the
// two. A server is only ever started from a command saved here, which the app
// saves after the person has approved it.

const (
	mcpMaxServers     = 8
	mcpMaxMessage     = 4 * 1024 * 1024
	mcpCallTimeout    = 60 * time.Second
	mcpStartTimeout   = 3 * time.Minute // the first start may install packages
	mcpIdleStop       = 10 * time.Minute
	mcpStderrTailSize = 4 * 1024
)

var (
	mcpIDPattern      = regexp.MustCompile(`^[a-z0-9][a-z0-9_-]{0,63}$`)
	mcpEnvNamePattern = regexp.MustCompile(`^[A-Za-z_][A-Za-z0-9_]*$`)

	errMcpNotFound = errors.New("MCP server not found")
)

// mcpInheritedEnv is all a local server sees of the bridge's own environment.
// API keys and tokens set for the bridge or the coding agents are not in it.
var mcpInheritedEnv = []string{
	"PATH", "HOME", "PREFIX", "TMPDIR", "SHELL", "USER", "LANG", "LC_ALL", "TZ",
	"LD_PRELOAD", "LD_LIBRARY_PATH", "ANDROID_DATA", "ANDROID_ROOT",
	"TERMUX_VERSION", "TERMUX__PREFIX", "TERMUX__ROOTFS",
}

var mcpInheritedEnvWindows = []string{
	"SystemRoot", "SystemDrive", "ComSpec", "PATHEXT", "TEMP", "TMP",
	"USERPROFILE", "APPDATA", "LOCALAPPDATA", "ProgramFiles", "Path",
}

type mcpServerSpec struct {
	ID      string            `json:"id"`
	Name    string            `json:"name"`
	Command string            `json:"command"`
	Args    []string          `json:"args"`
	Env     map[string]string `json:"env,omitempty"`
}

func (s mcpServerSpec) validate() error {
	if !mcpIDPattern.MatchString(s.ID) {
		return errors.New("invalid MCP server id")
	}
	if strings.TrimSpace(s.Command) == "" {
		return errors.New("command is required")
	}
	if len(s.Args) > 64 || len(s.Env) > 32 {
		return errors.New("too many arguments or environment variables")
	}
	for _, value := range append([]string{s.Command}, s.Args...) {
		if len(value) > 4096 || strings.ContainsAny(value, "\x00\n\r") {
			return errors.New("invalid command or argument")
		}
	}
	for name, value := range s.Env {
		upper := strings.ToUpper(name)
		if !mcpEnvNamePattern.MatchString(name) || len(value) > 8192 ||
			strings.ContainsRune(value, '\x00') {
			return fmt.Errorf("invalid environment variable %q", name)
		}
		if upper == "PATH" || strings.HasPrefix(upper, "LD_") {
			return fmt.Errorf("environment variable %q cannot be set", name)
		}
	}
	return nil
}

func (s mcpServerSpec) sameAs(o mcpServerSpec) bool {
	a, _ := json.Marshal(s)
	b, _ := json.Marshal(o)
	return bytes.Equal(a, b)
}

func (s mcpServerSpec) environment() []string {
	names := mcpInheritedEnv
	if runtime.GOOS == "windows" {
		names = append(append([]string(nil), names...), mcpInheritedEnvWindows...)
	}
	var env []string
	seen := map[string]struct{}{}
	for _, name := range names {
		key := name
		if runtime.GOOS == "windows" {
			key = strings.ToUpper(name)
		}
		if _, ok := seen[key]; ok {
			continue
		}
		if value, ok := os.LookupEnv(name); ok {
			seen[key] = struct{}{}
			env = append(env, key+"="+value)
		}
	}
	env = mergePathEnv(env)
	for name, value := range s.Env {
		env = append(env, name+"="+value)
	}
	return env
}

func (s mcpServerSpec) resolveBinary(env []string) (string, error) {
	command := strings.TrimSpace(s.Command)
	if filepath.IsAbs(command) {
		if isRegularExecutable(command) {
			return command, nil
		}
		return "", fmt.Errorf("%s was not found on this device", command)
	}
	if strings.ContainsAny(command, `/\`) {
		return "", errors.New("use a program name or a full path")
	}
	if found := lookPathIn(command, env); found != "" {
		return found, nil
	}
	if runtime.GOOS == "windows" {
		if found, err := exec.LookPath(command); err == nil && filepath.IsAbs(found) {
			return found, nil
		}
	}
	return "", fmt.Errorf("%s is not installed on this device", command)
}

type mcpMessage struct {
	JSONRPC string          `json:"jsonrpc"`
	ID      json.RawMessage `json:"id,omitempty"`
	Method  string          `json:"method,omitempty"`
	Params  json.RawMessage `json:"params,omitempty"`
	Result  json.RawMessage `json:"result,omitempty"`
	Error   json.RawMessage `json:"error,omitempty"`
}

func (m mcpMessage) hasID() bool {
	return len(m.ID) > 0 && !bytes.Equal(m.ID, []byte("null"))
}

type mcpProcess struct {
	cmd   *exec.Cmd
	stdin io.WriteCloser
	done  chan struct{}

	writeMu sync.Mutex

	mu         sync.Mutex
	nextID     int64
	pending    map[string]chan mcpMessage
	stderrTail []byte
	idle       *time.Timer

	initMu     sync.Mutex
	initResult json.RawMessage
	announced  bool
}

func startMcpProcess(spec mcpServerSpec, cwd string) (*mcpProcess, error) {
	env := spec.environment()
	binary, err := spec.resolveBinary(env)
	if err != nil {
		return nil, err
	}
	if err := os.MkdirAll(cwd, 0o700); err != nil {
		return nil, err
	}
	bin, prefix := scriptCommand(binary, env)
	// No shell: the arguments reach the program exactly as they were approved.
	cmd := exec.Command(bin, append(append([]string(nil), prefix...), spec.Args...)...)
	cmd.Dir = cwd
	cmd.Env = env
	configureExecProcessGroup(cmd)
	stdin, err := cmd.StdinPipe()
	if err != nil {
		return nil, err
	}
	stdout, err := cmd.StdoutPipe()
	if err != nil {
		return nil, err
	}
	p := &mcpProcess{
		cmd:     cmd,
		stdin:   stdin,
		done:    make(chan struct{}),
		pending: map[string]chan mcpMessage{},
	}
	cmd.Stderr = mcpStderr{p}
	if err := cmd.Start(); err != nil {
		return nil, err
	}
	p.idle = time.AfterFunc(mcpIdleStop, p.stopIfIdle)
	go func() {
		readLFLines(stdout, p.onLine)
		// Output has ended: the server is gone or no longer usable.
		killProcessTree(cmd)
		_ = cmd.Wait()
		p.idle.Stop()
		close(p.done)
	}()
	return p, nil
}

type mcpStderr struct{ p *mcpProcess }

func (w mcpStderr) Write(b []byte) (int, error) {
	w.p.mu.Lock()
	defer w.p.mu.Unlock()
	w.p.stderrTail = append(w.p.stderrTail, b...)
	if extra := len(w.p.stderrTail) - mcpStderrTailSize; extra > 0 {
		w.p.stderrTail = append([]byte(nil), w.p.stderrTail[extra:]...)
	}
	return len(b), nil
}

func (p *mcpProcess) alive() bool {
	select {
	case <-p.done:
		return false
	default:
		return true
	}
}

func (p *mcpProcess) stop() {
	_ = p.stdin.Close()
	killProcessTree(p.cmd)
	select {
	case <-p.done:
	case <-time.After(2 * time.Second):
	}
}

func (p *mcpProcess) stopIfIdle() {
	p.mu.Lock()
	busy := len(p.pending) > 0
	p.mu.Unlock()
	if busy {
		p.idle.Reset(mcpIdleStop)
		return
	}
	p.stop()
}

// stoppedError names the last thing the server printed, usually the reason.
func (p *mcpProcess) stoppedError() error {
	p.mu.Lock()
	defer p.mu.Unlock()
	lines := strings.Split(strings.TrimSpace(string(p.stderrTail)), "\n")
	last := strings.ToValidUTF8(strings.TrimSpace(lines[len(lines)-1]), "")
	if last == "" {
		return errors.New("the MCP server stopped")
	}
	if len(last) > 300 {
		last = strings.ToValidUTF8(last[:300], "")
	}
	return fmt.Errorf("the MCP server stopped: %s", last)
}

func (p *mcpProcess) send(message mcpMessage) error {
	message.JSONRPC = "2.0"
	encoded, err := json.Marshal(message)
	if err != nil {
		return err
	}
	p.writeMu.Lock()
	defer p.writeMu.Unlock()
	_, err = p.stdin.Write(append(encoded, '\n'))
	return err
}

func (p *mcpProcess) onLine(line string) {
	var message mcpMessage
	if json.Unmarshal([]byte(line), &message) != nil {
		return
	}
	if message.Method != "" {
		if !message.hasID() {
			return
		}
		// Requests from the server. Only ping is offered: the app does not
		// share folders with it or let it use the model.
		reply := mcpMessage{ID: message.ID}
		if message.Method == "ping" {
			reply.Result = json.RawMessage(`{}`)
		} else {
			reply.Error = json.RawMessage(`{"code":-32601,"message":"Method not found"}`)
		}
		go func() { _ = p.send(reply) }()
		return
	}
	if !message.hasID() {
		return
	}
	key := string(message.ID)
	p.mu.Lock()
	waiting, ok := p.pending[key]
	delete(p.pending, key)
	p.mu.Unlock()
	if ok {
		waiting <- message
	}
}

// call sends one request and waits for its answer. Ids are the bridge's own,
// so two callers that both start counting at 1 never get each other's reply.
func (p *mcpProcess) call(ctx context.Context, request mcpMessage) (mcpMessage, error) {
	answer := make(chan mcpMessage, 1)
	p.mu.Lock()
	p.nextID++
	key := fmt.Sprintf("%d", p.nextID)
	p.pending[key] = answer
	p.mu.Unlock()
	p.idle.Reset(mcpIdleStop)
	defer func() {
		p.mu.Lock()
		delete(p.pending, key)
		p.mu.Unlock()
	}()

	err := p.send(mcpMessage{
		ID:     json.RawMessage(key),
		Method: request.Method,
		Params: request.Params,
	})
	if err != nil {
		select {
		case <-p.done:
		case <-time.After(time.Second):
		}
		return mcpMessage{}, p.stoppedError()
	}
	select {
	case message := <-answer:
		message.ID = request.ID
		message.JSONRPC = "2.0"
		return message, nil
	case <-p.done:
		return mcpMessage{}, p.stoppedError()
	case <-ctx.Done():
		_ = p.send(mcpMessage{
			Method: "notifications/cancelled",
			Params: json.RawMessage(`{"requestId":` + key + `}`),
		})
		return mcpMessage{}, errors.New("the MCP server did not answer in time")
	}
}

// initialize runs the handshake once per process. The app opens a new MCP
// session for each call, and a stdio server accepts only one.
func (p *mcpProcess) initialize(ctx context.Context, request mcpMessage) (mcpMessage, error) {
	p.initMu.Lock()
	defer p.initMu.Unlock()
	if p.initResult != nil {
		return mcpMessage{JSONRPC: "2.0", ID: request.ID, Result: p.initResult}, nil
	}
	message, err := p.call(ctx, request)
	if err == nil && message.Result != nil {
		p.initResult = message.Result
	}
	return message, err
}

func (p *mcpProcess) announceInitialized() error {
	p.initMu.Lock()
	defer p.initMu.Unlock()
	if p.announced || p.initResult == nil {
		return nil
	}
	p.announced = true
	return p.send(mcpMessage{Method: "notifications/initialized"})
}

type McpManager struct {
	workspaceRoot string
	configPath    string

	mu        sync.Mutex
	closed    bool
	specs     map[string]mcpServerSpec
	processes map[string]*mcpProcess
}

func NewMcpManager(workspaceRoot, configDir string) *McpManager {
	m := &McpManager{
		workspaceRoot: workspaceRoot,
		configPath:    filepath.Join(configDir, "mcp-servers.json"),
		specs:         map[string]mcpServerSpec{},
		processes:     map[string]*mcpProcess{},
	}
	data, err := os.ReadFile(m.configPath)
	if err != nil {
		return m
	}
	var saved []mcpServerSpec
	if json.Unmarshal(data, &saved) == nil {
		for _, spec := range saved {
			if spec.validate() == nil && len(m.specs) < mcpMaxServers {
				m.specs[spec.ID] = spec
			}
		}
	}
	return m
}

func (m *McpManager) save() error {
	specs := make([]mcpServerSpec, 0, len(m.specs))
	for _, spec := range m.specs {
		specs = append(specs, spec)
	}
	sort.Slice(specs, func(i, j int) bool { return specs[i].ID < specs[j].ID })
	data, err := json.MarshalIndent(specs, "", "  ")
	if err != nil {
		return err
	}
	if err := os.MkdirAll(filepath.Dir(m.configPath), 0o700); err != nil {
		return err
	}
	// Environment values can hold keys, so only this user may read the file.
	tmp := m.configPath + ".tmp"
	if err := os.WriteFile(tmp, data, 0o600); err != nil {
		return err
	}
	return os.Rename(tmp, m.configPath)
}

func (m *McpManager) snapshot(spec mcpServerSpec) map[string]any {
	names := make([]string, 0, len(spec.Env))
	for name := range spec.Env {
		names = append(names, name)
	}
	sort.Strings(names)
	args := spec.Args
	if args == nil {
		args = []string{}
	}
	p := m.processes[spec.ID]
	return map[string]any{
		"id":       spec.ID,
		"name":     spec.Name,
		"command":  spec.Command,
		"args":     args,
		"envNames": names,
		"running":  p != nil && p.alive(),
	}
}

func (m *McpManager) List() []map[string]any {
	m.mu.Lock()
	defer m.mu.Unlock()
	out := make([]map[string]any, 0, len(m.specs))
	for _, spec := range m.specs {
		out = append(out, m.snapshot(spec))
	}
	sort.Slice(out, func(i, j int) bool {
		return out[i]["id"].(string) < out[j]["id"].(string)
	})
	return out
}

func (m *McpManager) Put(spec mcpServerSpec) (map[string]any, error) {
	if err := spec.validate(); err != nil {
		return nil, err
	}
	if _, err := spec.resolveBinary(spec.environment()); err != nil {
		return nil, err
	}
	m.mu.Lock()
	defer m.mu.Unlock()
	previous, exists := m.specs[spec.ID]
	if !exists && len(m.specs) >= mcpMaxServers {
		return nil, fmt.Errorf("at most %d local MCP servers", mcpMaxServers)
	}
	if spec.Env == nil {
		// The app keeps no values, so leaving them out means no change.
		spec.Env = previous.Env
	}
	m.specs[spec.ID] = spec
	if err := m.save(); err != nil {
		if exists {
			m.specs[spec.ID] = previous
		} else {
			delete(m.specs, spec.ID)
		}
		return nil, err
	}
	if exists && !previous.sameAs(spec) {
		m.stopLocked(spec.ID)
	}
	return m.snapshot(spec), nil
}

func (m *McpManager) Delete(id string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if _, ok := m.specs[id]; !ok {
		return errMcpNotFound
	}
	delete(m.specs, id)
	m.stopLocked(id)
	return m.save()
}

func (m *McpManager) stopLocked(id string) {
	if p := m.processes[id]; p != nil {
		p.stop()
		delete(m.processes, id)
	}
}

func (m *McpManager) CloseAll() {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.closed = true
	for id := range m.processes {
		m.stopLocked(id)
	}
}

func (m *McpManager) process(id string) (*mcpProcess, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	spec, ok := m.specs[id]
	if !ok || m.closed {
		return nil, errMcpNotFound
	}
	if p := m.processes[id]; p != nil && p.alive() {
		return p, nil
	}
	p, err := startMcpProcess(spec, filepath.Join(m.workspaceRoot, "mcp", id))
	if err != nil {
		return nil, err
	}
	m.processes[id] = p
	return p, nil
}

func (s *BridgeServer) handleMcpServers(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodGet {
		writeError(w, http.StatusMethodNotAllowed, "method not allowed")
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"servers": s.mcp.List()})
}

func (s *BridgeServer) handleMcpServer(w http.ResponseWriter, r *http.Request) {
	id, action, _ := strings.Cut(strings.TrimPrefix(r.URL.Path, "/v1/mcp/"), "/")
	switch {
	case action == "" && r.Method == http.MethodPut:
		var spec mcpServerSpec
		if err := json.NewDecoder(io.LimitReader(r.Body, 512*1024)).Decode(&spec); err != nil {
			writeError(w, http.StatusBadRequest, "invalid json")
			return
		}
		spec.ID = id
		saved, err := s.mcp.Put(spec)
		if err != nil {
			writeError(w, http.StatusBadRequest, err.Error())
			return
		}
		writeJSON(w, http.StatusOK, saved)
	case action == "" && r.Method == http.MethodDelete:
		if err := s.mcp.Delete(id); errors.Is(err, errMcpNotFound) {
			writeError(w, http.StatusNotFound, err.Error())
		} else if err != nil {
			writeError(w, http.StatusInternalServerError, err.Error())
		} else {
			writeJSON(w, http.StatusOK, map[string]any{"deleted": true, "id": id})
		}
	case action == "rpc" && r.Method == http.MethodPost:
		s.handleMcpRPC(w, r, id)
	case action == "" || action == "rpc":
		writeError(w, http.StatusMethodNotAllowed, "method not allowed")
	default:
		writeError(w, http.StatusNotFound, "unknown MCP action")
	}
}

func (s *BridgeServer) handleMcpRPC(w http.ResponseWriter, r *http.Request, id string) {
	body, err := io.ReadAll(io.LimitReader(r.Body, mcpMaxMessage+1))
	if err != nil {
		writeError(w, http.StatusBadRequest, "could not read the request")
		return
	}
	if len(body) > mcpMaxMessage {
		writeError(w, http.StatusRequestEntityTooLarge, "message too large")
		return
	}
	var request mcpMessage
	if json.Unmarshal(body, &request) != nil || request.Method == "" {
		writeError(w, http.StatusBadRequest, "expected one JSON-RPC request")
		return
	}
	p, err := s.mcp.process(id)
	if errors.Is(err, errMcpNotFound) {
		writeError(w, http.StatusNotFound, err.Error())
		return
	}
	if err != nil {
		writeError(w, http.StatusBadGateway, err.Error())
		return
	}
	if !request.hasID() {
		if request.Method == "notifications/initialized" {
			if err := p.announceInitialized(); err != nil {
				writeError(w, http.StatusBadGateway, p.stoppedError().Error())
				return
			}
		}
		w.WriteHeader(http.StatusAccepted)
		return
	}
	timeout := mcpCallTimeout
	if request.Method == "initialize" {
		timeout = mcpStartTimeout
	}
	ctx, cancel := context.WithTimeout(r.Context(), timeout)
	defer cancel()
	var answer mcpMessage
	if request.Method == "initialize" {
		answer, err = p.initialize(ctx, request)
	} else {
		answer, err = p.call(ctx, request)
	}
	if err != nil {
		writeError(w, http.StatusBadGateway, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, answer)
}
