package main

import (
	"bytes"
	"context"
	"crypto/sha256"
	"crypto/tls"
	"encoding/hex"
	"fmt"
	"io"
	"net"
	"net/http"
	"net/http/httptest"
	"net/url"
	"os"
	"strings"
	"testing"
	"time"
)

const testShareKey = "blrm_0123456789abcdef0123456789abcdef"

func shareTestServer(t *testing.T, upstream http.Handler, upstreamKey string) (*httptest.Server, *httptest.Server) {
	t.Helper()
	model := httptest.NewServer(upstream)
	t.Cleanup(model.Close)
	target, _ := url.Parse(model.URL)
	door := httptest.NewServer(newShareHandler(target, testShareKey, upstreamKey, func(string, ...any) {}))
	t.Cleanup(door.Close)
	return door, model
}

func shareRequest(t *testing.T, method, url, key, body string, headers map[string]string) (*http.Response, string) {
	t.Helper()
	req, err := http.NewRequest(method, url, strings.NewReader(body))
	if err != nil {
		t.Fatal(err)
	}
	if key != "" {
		req.Header.Set("Authorization", "Bearer "+key)
	}
	for name, value := range headers {
		req.Header.Set(name, value)
	}
	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		t.Fatal(err)
	}
	defer resp.Body.Close()
	data, _ := io.ReadAll(resp.Body)
	return resp, string(data)
}

func TestShare_KeyRoutesAndHeaders(t *testing.T) {
	var got *http.Request
	door, _ := shareTestServer(t, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		got = r.Clone(context.Background())
		fmt.Fprint(w, `{"data":[]}`)
	}), "upstream-secret")

	for name, tc := range map[string]struct {
		method, path, key string
		headers           map[string]string
		want              int
	}{
		"no key":         {"GET", "/v1/models", "", nil, 401},
		"wrong key":      {"GET", "/v1/models", "blrm_nope", nil, 401},
		"list":           {"GET", "/v1/models", testShareKey, nil, 200},
		"chat":           {"POST", "/v1/chat/completions", testShareKey, nil, 200},
		"wrong method":   {"DELETE", "/v1/models", testShareKey, nil, 404},
		"ollama delete":  {"DELETE", "/api/delete", testShareKey, nil, 404},
		"ollama pull":    {"POST", "/api/pull", testShareKey, nil, 404},
		"dot segments":   {"POST", "/v1/models/../../api/pull", testShareKey, nil, 404},
		"escaped path":   {"POST", "/v1/chat%2fcompletions/../../api/pull", testShareKey, nil, 404},
		"from a website": {"GET", "/v1/models", testShareKey, map[string]string{"Origin": "https://example.com"}, 403},
	} {
		got = nil
		resp, _ := shareRequest(t, tc.method, door.URL+tc.path, tc.key, "{}", tc.headers)
		if resp.StatusCode != tc.want {
			t.Errorf("%s: got %d, want %d", name, resp.StatusCode, tc.want)
		}
		if (got != nil) != (tc.want == 200) {
			t.Errorf("%s: reached the model server: %v", name, got != nil)
		}
		if resp.Header.Get("Server") != shareServerName && tc.want != 200 {
			t.Errorf("%s: answer does not say who it is", name)
		}
	}

	shareRequest(t, "GET", door.URL+"/v1/models?x=1", testShareKey, "", map[string]string{"Cookie": "a=b"})
	if got.Header.Get("Authorization") != "Bearer upstream-secret" {
		t.Errorf("the phone's key must be swapped for the server's own, got %q", got.Header.Get("Authorization"))
	}
	if got.Header.Get("Cookie") != "" || got.URL.RawQuery != "" {
		t.Errorf("cookie or query was passed on: %q %q", got.Header.Get("Cookie"), got.URL.RawQuery)
	}
}

func TestShare_WrongKeysAreLimited(t *testing.T) {
	door, _ := shareTestServer(t, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {}), "")
	// Looking without a key is how the app finds a computer; it never counts.
	for i := 0; i < shareWrongKeyLimit*2; i++ {
		if resp, _ := shareRequest(t, "GET", door.URL+"/v1/models", "", "", nil); resp.StatusCode != 401 {
			t.Fatalf("search %d: got %d", i, resp.StatusCode)
		}
	}
	for i := 0; i < shareWrongKeyLimit; i++ {
		shareRequest(t, "GET", door.URL+"/v1/models", "guess", "", nil)
	}
	if resp, _ := shareRequest(t, "GET", door.URL+"/v1/models", testShareKey, "", nil); resp.StatusCode != 429 {
		t.Fatalf("after %d wrong keys: got %d, want 429", shareWrongKeyLimit, resp.StatusCode)
	}

	now := time.Unix(1000, 0)
	limiter := &wrongKeyLimiter{now: func() time.Time { return now }, tries: map[string][]time.Time{}}
	for i := 0; i < shareWrongKeyLimit; i++ {
		limiter.add("a")
	}
	if !limiter.blocked("a") || limiter.blocked("b") {
		t.Fatal("the limit is per address")
	}
	now = now.Add(shareWrongKeySpan + time.Second)
	if limiter.blocked("a") {
		t.Fatal("the limit ends after a while")
	}
}

func TestShare_StreamsPieceByPiece(t *testing.T) {
	next := make(chan struct{})
	door, _ := shareTestServer(t, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "text/event-stream")
		fmt.Fprint(w, "data: one\n\n")
		w.(http.Flusher).Flush()
		<-next
		fmt.Fprint(w, "data: two\n\n")
	}), "")
	req, _ := http.NewRequest("POST", door.URL+"/v1/chat/completions", strings.NewReader("{}"))
	req.Header.Set("Authorization", "Bearer "+testShareKey)
	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		t.Fatal(err)
	}
	defer resp.Body.Close()
	buf := make([]byte, 64)
	n, err := resp.Body.Read(buf)
	if err != nil || !strings.Contains(string(buf[:n]), "one") {
		t.Fatalf("the first piece did not arrive on its own: %q %v", buf[:n], err)
	}
	close(next)
	rest, _ := io.ReadAll(resp.Body)
	if !strings.Contains(string(rest), "two") {
		t.Fatalf("the rest is missing: %q", rest)
	}
}

func TestShare_StopsTheModelWhenThePhoneLeaves(t *testing.T) {
	stopped := make(chan struct{})
	door, _ := shareTestServer(t, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		_, _ = io.Copy(io.Discard, r.Body)
		fmt.Fprint(w, "data: one\n\n")
		w.(http.Flusher).Flush()
		<-r.Context().Done()
		close(stopped)
	}), "")
	ctx, cancel := context.WithCancel(context.Background())
	req, _ := http.NewRequestWithContext(ctx, "POST", door.URL+"/v1/chat/completions", strings.NewReader("{}"))
	req.Header.Set("Authorization", "Bearer "+testShareKey)
	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		t.Fatal(err)
	}
	_, _ = resp.Body.Read(make([]byte, 8))
	cancel()
	resp.Body.Close()
	select {
	case <-stopped:
	case <-time.After(5 * time.Second):
		t.Fatal("the model server kept writing")
	}
}

func TestShare_ModelServerGone(t *testing.T) {
	door, model := shareTestServer(t, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {}), "")
	model.Close()
	resp, body := shareRequest(t, "GET", door.URL+"/v1/models", testShareKey, "", nil)
	if resp.StatusCode != 502 || !strings.Contains(body, "upstream_unavailable") {
		t.Fatalf("got %d %s", resp.StatusCode, body)
	}
}

func TestShare_IdentityStaysUntilRenewed(t *testing.T) {
	dir := t.TempDir()
	first, err := loadShareIdentity(dir, false)
	if err != nil {
		t.Fatal(err)
	}
	again, err := loadShareIdentity(dir, false)
	if err != nil || again.key != first.key || again.fingerprint != first.fingerprint {
		t.Fatalf("a restart must keep phones paired: %v", err)
	}
	renewed, err := loadShareIdentity(dir, true)
	if err != nil || renewed.key == first.key || renewed.fingerprint == first.fingerprint {
		t.Fatalf("--new-key must cut old phones off: %v", err)
	}
	if err := os.WriteFile(shareKeyFile(dir), []byte("short"), 0o600); err != nil {
		t.Fatal(err)
	}
	if _, err := loadShareIdentity(dir, false); err == nil {
		t.Fatal("a damaged key must not be replaced silently")
	}
}

func TestShare_ServesTheFingerprintInTheLink(t *testing.T) {
	id, err := loadShareIdentity(t.TempDir(), false)
	if err != nil {
		t.Fatal(err)
	}
	listener, err := net.Listen("tcp4", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	ctx, cancel := context.WithCancel(context.Background())
	done := make(chan error, 1)
	go func() {
		done <- serveShare(ctx, listener, id, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {}))
	}()
	conn, err := tls.Dial("tcp", listener.Addr().String(), &tls.Config{InsecureSkipVerify: true})
	if err != nil {
		t.Fatal(err)
	}
	sum := sha256.Sum256(conn.ConnectionState().PeerCertificates[0].Raw)
	conn.Close()

	link, err := url.Parse(buildShareLink("192.168.1.20", 8766, id, "Work PC & co"))
	if err != nil {
		t.Fatal(err)
	}
	q := link.Query()
	if link.Scheme != "blorple" || link.Host != "models" || q.Get("v") != "1" ||
		q.Get("url") != "https://192.168.1.20:8766" || q.Get("key") != id.key ||
		q.Get("name") != "Work PC & co" || q.Get("fp") != hex.EncodeToString(sum[:]) {
		t.Fatalf("link does not match the server: %s", link)
	}
	if picture, err := renderQR(link.String()); err != nil || !strings.Contains(picture, "▀") {
		t.Fatalf("no QR code: %v", err)
	}
	cancel()
	if err := <-done; err != nil {
		t.Fatal(err)
	}
}

func TestShare_UpstreamAddress(t *testing.T) {
	for raw, want := range map[string]string{
		"http://127.0.0.1:11434":     "http://127.0.0.1:11434",
		"http://localhost:1234/v1/":  "http://localhost:1234",
		"http://[::1]:8080/v1":       "http://[::1]:8080",
		"http://127.0.0.1:9/api?x=1": "http://127.0.0.1:9/api",
	} {
		u, err := parseUpstream(raw, false)
		if err != nil || u.String() != want {
			t.Errorf("%s: got %v %v, want %s", raw, u, err, want)
		}
	}
	for _, raw := range []string{"http://192.168.1.5:11434", "http://example.com", "file:///etc/passwd", "127.0.0.1:11434", "http://a:b@127.0.0.1"} {
		if u, err := parseUpstream(raw, false); err == nil {
			t.Errorf("%s must be refused, got %s", raw, u)
		}
	}
	if _, err := parseUpstream("http://192.168.1.5:11434", true); err != nil {
		t.Error(err)
	}
}

func TestCLI_ShareModels_SaysWhatIsMissing(t *testing.T) {
	model := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		http.NotFound(w, r)
	}))
	defer model.Close()
	app, _, stderr := newTestCLIApp(t)
	for _, tc := range []struct {
		args []string
		want string
	}{
		{[]string{"--url", model.URL}, "No model server answers"},
		{[]string{"--url", "http://192.168.1.5:1"}, "--allow-remote-upstream"},
		{[]string{"--upstream-key-env", "BLORPLE_TEST_NOT_SET"}, "is empty"},
		{[]string{"--port", "0"}, "--port"},
	} {
		stderr.Reset()
		if code := app.Run(append([]string{"share-models"}, tc.args...)); code != 1 {
			t.Errorf("%v: exit %d", tc.args, code)
		}
		if !bytes.Contains(stderr.Bytes(), []byte(tc.want)) {
			t.Errorf("%v: got %q, want %q", tc.args, stderr.String(), tc.want)
		}
	}
}
