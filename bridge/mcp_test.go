package main

import (
	"bufio"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"testing"
)

// TestMain lets the test binary stand in for a local MCP server.
func TestMain(m *testing.M) {
	if len(os.Args) > 1 && os.Args[1] == "fake-mcp-server" {
		fakeMcpServer(os.Args[2:])
		return
	}
	os.Exit(m.Run())
}

func fakeMcpServer(args []string) {
	handshakes := 0
	out := json.NewEncoder(os.Stdout)
	in := bufio.NewScanner(os.Stdin)
	for in.Scan() {
		var msg mcpMessage
		if json.Unmarshal(in.Bytes(), &msg) != nil || !msg.hasID() {
			continue
		}
		reply := map[string]any{"jsonrpc": "2.0", "id": msg.ID}
		switch msg.Method {
		case "initialize":
			handshakes++
			reply["result"] = map[string]any{"protocolVersion": "2025-06-18"}
		case "crash":
			fmt.Fprintln(os.Stderr, "missing API key")
			os.Exit(3)
		default:
			fmt.Fprintln(os.Stdout, "a stray log line")
			reply["result"] = map[string]any{
				"echo":       msg.Params,
				"args":       args,
				"env":        os.Environ(),
				"handshakes": handshakes,
				"pid":        os.Getpid(),
			}
		}
		_ = out.Encode(reply)
	}
}

func readBody(t *testing.T, resp *http.Response) map[string]any {
	t.Helper()
	defer resp.Body.Close()
	data, _ := io.ReadAll(resp.Body)
	var out map[string]any
	_ = json.Unmarshal(data, &out)
	return out
}

func fakeSpec(args ...string) map[string]any {
	return map[string]any{
		"name":    "Fake",
		"command": os.Args[0],
		"args":    append([]string{"fake-mcp-server"}, args...),
		"env":     map[string]string{"FAKE_KEY": "secret-value"},
	}
}

func TestMcpStdioRelay(t *testing.T) {
	t.Setenv("OPENAI_API_KEY", "bridge-only")
	ts, bridge, token := newTestServer(t)
	base := ts.URL + "/v1/mcp/fake"
	rpc := func(id any, method string, params any) (int, map[string]any) {
		body := map[string]any{"jsonrpc": "2.0", "method": method, "params": params}
		if id != nil {
			body["id"] = id
		}
		resp := doAuthReq(t, http.MethodPost, base+"/rpc", token, body)
		return resp.StatusCode, readBody(t, resp)
	}

	if status, _ := rpc(1, "initialize", nil); status != http.StatusNotFound {
		t.Fatalf("a server nobody saved must not run, got %d", status)
	}
	resp := doAuthReq(t, http.MethodPut, base, token, fakeSpec("a b; rm -rf /", "$HOME"))
	saved := readBody(t, resp)
	if resp.StatusCode != http.StatusOK || saved["running"] != false {
		t.Fatalf("save failed: %d %v", resp.StatusCode, saved)
	}

	for i := 0; i < 2; i++ {
		if status, reply := rpc("init", "initialize", map[string]any{}); status != 200 || reply["id"] != "init" || reply["result"] == nil {
			t.Fatalf("initialize: %d %v", status, reply)
		}
		if status, _ := rpc(nil, "notifications/initialized", nil); status != http.StatusAccepted {
			t.Fatalf("notification: %d", status)
		}
	}

	_, reply := rpc(7, "tools/list", map[string]any{"n": 1})
	result, _ := reply["result"].(map[string]any)
	if result == nil || result["handshakes"] != float64(1) {
		t.Fatalf("the handshake must reach the server once: %v", reply)
	}
	if got := fmt.Sprint(result["args"]); got != "[a b; rm -rf / $HOME]" {
		t.Fatalf("arguments must arrive untouched, got %s", got)
	}
	env := fmt.Sprint(result["env"])
	if !strings.Contains(env, "FAKE_KEY=secret-value") || strings.Contains(env, "bridge-only") || strings.Contains(env, token) {
		t.Fatalf("unexpected environment")
	}

	// Callers that use the same id at the same time each get their own answer.
	var wg sync.WaitGroup
	for i := 0; i < 12; i++ {
		wg.Add(1)
		go func(n int) {
			defer wg.Done()
			_, reply := rpc(1, "tools/call", map[string]any{"n": n})
			res, _ := reply["result"].(map[string]any)
			echo, _ := res["echo"].(map[string]any)
			if echo["n"] != float64(n) {
				t.Errorf("caller %d got %v", n, reply)
			}
		}(i)
	}
	wg.Wait()

	status, failed := rpc(9, "crash", nil)
	if status != http.StatusBadGateway || !strings.Contains(fmt.Sprint(failed["error"]), "missing API key") {
		t.Fatalf("crash must name the reason: %d %v", status, failed)
	}
	if status, reply := rpc(10, "initialize", nil); status != 200 || reply["result"] == nil {
		t.Fatalf("the server must start again: %d %v", status, reply)
	}

	list := readBody(t, doAuthReq(t, http.MethodGet, ts.URL+"/v1/mcp", token, nil))
	if text := fmt.Sprint(list); !strings.Contains(text, "FAKE_KEY") || strings.Contains(text, "secret-value") {
		t.Fatalf("list must name variables and hide values: %v", text)
	}

	edited := fakeSpec("new")
	delete(edited, "env")
	doAuthReq(t, http.MethodPut, base, token, edited).Body.Close()
	_, reply = rpc(11, "tools/list", nil)
	if text := fmt.Sprint(reply["result"]); !strings.Contains(text, "args:[new]") || !strings.Contains(text, "FAKE_KEY=secret-value") {
		t.Fatal("an edit without values must restart the server and keep them")
	}

	process := bridge.mcp.processes["fake"]
	doAuthReq(t, http.MethodDelete, base, token, nil).Body.Close()
	if process.alive() {
		t.Fatal("removing a server must stop it")
	}
	if status, _ := rpc(1, "initialize", nil); status != http.StatusNotFound {
		t.Fatalf("removed server still answers: %d", status)
	}
}

func TestMcpServersSurviveRestart(t *testing.T) {
	config := t.TempDir()
	m := NewMcpManager(t.TempDir(), config)
	spec := mcpServerSpec{ID: "fake", Command: os.Args[0], Args: []string{"fake-mcp-server"}}
	if _, err := m.Put(spec); err != nil {
		t.Fatal(err)
	}
	if got := NewMcpManager(t.TempDir(), config).List(); len(got) != 1 || got[0]["id"] != "fake" {
		t.Fatalf("unexpected servers after a restart: %v", got)
	}
	if info, err := os.Stat(filepath.Join(config, "mcp-servers.json")); err != nil || info.Size() == 0 {
		t.Fatal("nothing saved")
	}
}

func TestMcpSpecValidation(t *testing.T) {
	good := mcpServerSpec{ID: "ok", Command: os.Args[0]}
	bad := map[string]mcpServerSpec{
		"id":       {ID: "../x", Command: os.Args[0]},
		"command":  {ID: "ok"},
		"relative": {ID: "ok", Command: "./server"},
		"missing":  {ID: "ok", Command: "no-such-program-here"},
		"newline":  {ID: "ok", Command: os.Args[0], Args: []string{"a\nb"}},
		"env name": {ID: "ok", Command: os.Args[0], Env: map[string]string{"A B": "1"}},
		"preload":  {ID: "ok", Command: os.Args[0], Env: map[string]string{"LD_PRELOAD": "x"}},
		"path":     {ID: "ok", Command: os.Args[0], Env: map[string]string{"Path": "x"}},
	}
	m := NewMcpManager(t.TempDir(), t.TempDir())
	if _, err := m.Put(good); err != nil {
		t.Fatal(err)
	}
	for name, spec := range bad {
		if _, err := m.Put(spec); err == nil {
			t.Errorf("%s: expected a refusal", name)
		}
	}
	for i := 0; i < mcpMaxServers; i++ {
		_, err := m.Put(mcpServerSpec{ID: fmt.Sprintf("s%d", i), Command: os.Args[0]})
		if i == mcpMaxServers-1 && err == nil {
			t.Error("expected the server limit to hold")
		}
	}
}
