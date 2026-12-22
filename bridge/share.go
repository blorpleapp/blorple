package main

import (
	"context"
	"crypto/ecdsa"
	"crypto/elliptic"
	"crypto/rand"
	"crypto/sha256"
	"crypto/tls"
	"crypto/x509"
	"crypto/x509/pkix"
	"encoding/hex"
	"encoding/json"
	"encoding/pem"
	"errors"
	"flag"
	"fmt"
	"io"
	"log"
	"math/big"
	"net"
	"net/http"
	"net/http/httputil"
	"net/url"
	"os"
	"os/signal"
	"path/filepath"
	"strconv"
	"strings"
	"sync"
	"syscall"
	"time"

	"rsc.io/qr"

	"blorple-bridge/internal/ui"
)

const (
	defaultSharePort   = 8766
	maxShareBodyBytes  = 64 << 20
	shareWrongKeyLimit = 20
	shareWrongKeySpan  = 10 * time.Minute
	// Tells the app what answered when it searches the network.
	shareServerName = "blorple-share"
)

// Where local model servers listen by default.
var modelServerPorts = []struct {
	port int
	name string
}{
	{11434, "Ollama"},
	{1234, "LM Studio"},
	{8080, "llama.cpp"},
	{8000, "vLLM"},
	{1337, "Jan"},
}

// Only what a chat needs. Ollama can also pull and delete models over HTTP,
// and a paired phone has no business doing that.
var sharedRoutes = map[string]string{
	"/v1/models":           http.MethodGet,
	"/v1/chat/completions": http.MethodPost,
	"/v1/completions":      http.MethodPost,
	"/v1/embeddings":       http.MethodPost,
}

// shareIdentity is what a paired phone remembers about this computer.
type shareIdentity struct {
	key         string
	certificate tls.Certificate
	fingerprint string
}

func shareKeyFile(dir string) string  { return filepath.Join(dir, "share-key") }
func shareCertFile(dir string) string { return filepath.Join(dir, "share-cert.pem") }

// loadShareIdentity returns the key and certificate of this computer and
// creates them the first time. With renew it replaces both, which cuts off
// every phone paired before.
func loadShareIdentity(dir string, renew bool) (*shareIdentity, error) {
	if !renew {
		id, err := readShareIdentity(dir)
		if err == nil {
			return id, nil
		}
		if !errors.Is(err, os.ErrNotExist) {
			return nil, err
		}
	}
	certPEM, err := newShareCertificate(time.Now())
	if err != nil {
		return nil, fmt.Errorf("cannot create a certificate: %w", err)
	}
	if err := writeTokenFileAtomic(shareCertFile(dir), strings.TrimSpace(string(certPEM))); err != nil {
		return nil, err
	}
	if err := writeTokenFileAtomic(shareKeyFile(dir), "blrm_"+randomHex(32)); err != nil {
		return nil, err
	}
	return readShareIdentity(dir)
}

func readShareIdentity(dir string) (*shareIdentity, error) {
	for _, path := range []string{shareKeyFile(dir), shareCertFile(dir)} {
		info, err := os.Stat(path)
		if err != nil {
			return nil, err
		}
		if err := checkTokenFilePermissions(path, info.Mode().Perm()); err != nil {
			return nil, err
		}
	}
	rawKey, err := os.ReadFile(shareKeyFile(dir))
	if err != nil {
		return nil, err
	}
	key := strings.TrimSpace(string(rawKey))
	if len(key) < 32 {
		return nil, fmt.Errorf("%s is damaged; run: blorple share-models --new-key", shareKeyFile(dir))
	}
	rawCert, err := os.ReadFile(shareCertFile(dir))
	if err != nil {
		return nil, err
	}
	cert, err := tls.X509KeyPair(rawCert, rawCert)
	if err != nil {
		return nil, fmt.Errorf("%s is damaged; run: blorple share-models --new-key", shareCertFile(dir))
	}
	sum := sha256.Sum256(cert.Certificate[0])
	return &shareIdentity{key: key, certificate: cert, fingerprint: hex.EncodeToString(sum[:])}, nil
}

// newShareCertificate returns a self-signed certificate and its key as PEM.
// Phones check its fingerprint, not its name, so it needs no authority.
func newShareCertificate(now time.Time) ([]byte, error) {
	private, err := ecdsa.GenerateKey(elliptic.P256(), rand.Reader)
	if err != nil {
		return nil, err
	}
	serial, err := rand.Int(rand.Reader, new(big.Int).Lsh(big.NewInt(1), 127))
	if err != nil {
		return nil, err
	}
	template := &x509.Certificate{
		SerialNumber: serial,
		Subject:      pkix.Name{CommonName: shareServerName},
		NotBefore:    now.Add(-24 * time.Hour),
		NotAfter:     now.AddDate(10, 0, 0),
		KeyUsage:     x509.KeyUsageDigitalSignature,
		ExtKeyUsage:  []x509.ExtKeyUsage{x509.ExtKeyUsageServerAuth},
	}
	der, err := x509.CreateCertificate(rand.Reader, template, template, &private.PublicKey, private)
	if err != nil {
		return nil, err
	}
	keyDER, err := x509.MarshalPKCS8PrivateKey(private)
	if err != nil {
		return nil, err
	}
	out := pem.EncodeToMemory(&pem.Block{Type: "CERTIFICATE", Bytes: der})
	return append(out, pem.EncodeToMemory(&pem.Block{Type: "PRIVATE KEY", Bytes: keyDER})...), nil
}

// wrongKeyLimiter slows down guessing, per address.
type wrongKeyLimiter struct {
	mu    sync.Mutex
	now   func() time.Time
	tries map[string][]time.Time
}

func (l *wrongKeyLimiter) recent(addr string) []time.Time {
	cutoff := l.now().Add(-shareWrongKeySpan)
	kept := l.tries[addr][:0]
	for _, at := range l.tries[addr] {
		if at.After(cutoff) {
			kept = append(kept, at)
		}
	}
	if len(kept) == 0 {
		delete(l.tries, addr)
		return nil
	}
	l.tries[addr] = kept
	return kept
}

func (l *wrongKeyLimiter) blocked(addr string) bool {
	l.mu.Lock()
	defer l.mu.Unlock()
	return len(l.recent(addr)) >= shareWrongKeyLimit
}

func (l *wrongKeyLimiter) add(addr string) {
	l.mu.Lock()
	defer l.mu.Unlock()
	// A wrong key per address is tiny, but the addresses are not ours to trust.
	if len(l.tries) > 4096 {
		l.tries = map[string][]time.Time{}
	}
	l.tries[addr] = append(l.recent(addr), l.now())
}

func shareError(w http.ResponseWriter, status int, code, message string) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(map[string]any{
		"error": map[string]string{"code": code, "message": message},
	})
}

type statusRecorder struct {
	http.ResponseWriter
	status int
}

func (s *statusRecorder) WriteHeader(status int) {
	if s.status == 0 {
		s.status = status
	}
	s.ResponseWriter.WriteHeader(status)
}

func (s *statusRecorder) Write(p []byte) (int, error) {
	if s.status == 0 {
		s.status = http.StatusOK
	}
	return s.ResponseWriter.Write(p)
}

// Unwrap lets the proxy flush through to the real writer.
func (s *statusRecorder) Unwrap() http.ResponseWriter { return s.ResponseWriter }

// newShareHandler guards upstream: key first, then a short list of routes.
func newShareHandler(upstream *url.URL, key, upstreamKey string, logf func(string, ...any)) http.Handler {
	limiter := &wrongKeyLimiter{now: time.Now, tries: map[string][]time.Time{}}
	proxy := &httputil.ReverseProxy{
		FlushInterval: -1,
		Rewrite: func(r *httputil.ProxyRequest) {
			r.SetURL(upstream)
			r.Out.Host = upstream.Host
			r.Out.URL.RawQuery = ""
			for _, name := range []string{"Authorization", "Cookie", "Origin", "Referer"} {
				r.Out.Header.Del(name)
			}
			if upstreamKey != "" {
				r.Out.Header.Set("Authorization", "Bearer "+upstreamKey)
			}
		},
		ErrorLog: log.New(io.Discard, "", 0),
		ErrorHandler: func(w http.ResponseWriter, r *http.Request, err error) {
			var tooLarge *http.MaxBytesError
			if errors.As(err, &tooLarge) {
				shareError(w, http.StatusRequestEntityTooLarge, "too_large", "The request is larger than 64 MB.")
				return
			}
			shareError(w, http.StatusBadGateway, "upstream_unavailable", "The model server on this computer does not answer.")
		},
	}
	guarded := http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Server", shareServerName)
		addr, _, err := net.SplitHostPort(r.RemoteAddr)
		if err != nil {
			addr = r.RemoteAddr
		}
		if limiter.blocked(addr) {
			shareError(w, http.StatusTooManyRequests, "too_many_tries", "Too many wrong keys. Wait ten minutes.")
			return
		}
		if r.Header.Get("Origin") != "" {
			shareError(w, http.StatusForbidden, "origin", "Web pages cannot use this server.")
			return
		}
		if !constantTimeEqual(extractBearerToken(r), key) {
			// Asking without a key is how the app finds this computer.
			if r.Header.Get("Authorization") != "" {
				limiter.add(addr)
			}
			shareError(w, http.StatusUnauthorized, "unauthorized", "Pair this device first.")
			return
		}
		if method, ok := sharedRoutes[r.URL.Path]; !ok || method != r.Method {
			shareError(w, http.StatusNotFound, "not_found", "This is not shared.")
			return
		}
		r.Body = http.MaxBytesReader(w, r.Body, maxShareBodyBytes)
		proxy.ServeHTTP(w, r)
	})
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		rec := &statusRecorder{ResponseWriter: w}
		// Also logs a stream that the phone hung up on.
		defer func() {
			path := r.URL.Path
			if _, known := sharedRoutes[path]; !known {
				path = "(other)"
			}
			logf("%s  %s  %s  %d", time.Now().Format("15:04:05"), r.RemoteAddr, path, rec.status)
		}()
		guarded.ServeHTTP(rec, r)
	})
}

// modelServerAnswers reports whether base lists models the OpenAI way. A 401
// counts: it is a model server that wants its own key.
func modelServerAnswers(client *http.Client, base, key string) (bool, int) {
	req, err := http.NewRequest(http.MethodGet, strings.TrimRight(base, "/")+"/v1/models", nil)
	if err != nil {
		return false, 0
	}
	if key != "" {
		req.Header.Set("Authorization", "Bearer "+key)
	}
	resp, err := client.Do(req)
	if err != nil {
		return false, 0
	}
	defer resp.Body.Close()
	if resp.StatusCode == http.StatusUnauthorized {
		return true, resp.StatusCode
	}
	if resp.StatusCode != http.StatusOK {
		return false, resp.StatusCode
	}
	var list struct {
		Data *[]json.RawMessage `json:"data"`
	}
	err = json.NewDecoder(io.LimitReader(resp.Body, 8<<20)).Decode(&list)
	return err == nil && list.Data != nil, resp.StatusCode
}

func parseUpstream(raw string, allowRemote bool) (*url.URL, error) {
	u, err := url.Parse(strings.TrimSpace(raw))
	if err != nil || (u.Scheme != "http" && u.Scheme != "https") || u.Hostname() == "" || u.User != nil {
		return nil, fmt.Errorf("%q is not an address like http://127.0.0.1:11434", raw)
	}
	// The app always asks for /v1/..., so a trailing /v1 would be doubled.
	u.Path = strings.TrimSuffix(strings.TrimRight(u.Path, "/"), "/v1")
	u.RawQuery, u.Fragment = "", ""
	host := u.Hostname()
	ip := net.ParseIP(host)
	if !allowRemote && host != "localhost" && (ip == nil || !ip.IsLoopback()) {
		return nil, fmt.Errorf("%s is not on this computer; add --allow-remote-upstream if you mean it", host)
	}
	return u, nil
}

// lanAddresses lists the private IPv4 addresses of this computer, the one of
// the default route first.
func lanAddresses() []string {
	var out []string
	seen := map[string]bool{}
	add := func(ip net.IP) {
		v4 := ip.To4()
		if v4 == nil || v4.IsLoopback() || seen[v4.String()] {
			return
		}
		tailscale := v4[0] == 100 && v4[1] >= 64 && v4[1] <= 127
		if !v4.IsPrivate() && !tailscale {
			return
		}
		seen[v4.String()] = true
		out = append(out, v4.String())
	}
	// Choosing a route for UDP sends nothing.
	if conn, err := net.Dial("udp4", "192.0.2.1:9"); err == nil {
		if local, ok := conn.LocalAddr().(*net.UDPAddr); ok {
			add(local.IP)
		}
		_ = conn.Close()
	}
	addrs, _ := net.InterfaceAddrs()
	for _, addr := range addrs {
		if ipNet, ok := addr.(*net.IPNet); ok {
			add(ipNet.IP)
		}
	}
	return out
}

func buildShareLink(host string, port int, id *shareIdentity, name string) string {
	v := url.Values{}
	v.Set("v", "1")
	v.Set("url", "https://"+net.JoinHostPort(host, strconv.Itoa(port)))
	v.Set("fp", id.fingerprint)
	v.Set("key", id.key)
	v.Set("name", name)
	return "blorple://models?" + v.Encode()
}

// renderQR draws text dark on light with half blocks, two rows per line, so it
// also scans from a dark terminal.
func renderQR(text string) (string, error) {
	code, err := qr.Encode(text, qr.L)
	if err != nil {
		return "", err
	}
	const quiet = 4
	var b strings.Builder
	for y := -quiet; y < code.Size+quiet; y += 2 {
		b.WriteString("\x1b[38;2;0;0;0;48;2;255;255;255m")
		for x := -quiet; x < code.Size+quiet; x++ {
			switch top, bottom := code.Black(x, y), code.Black(x, y+1); {
			case top && bottom:
				b.WriteString("█")
			case top:
				b.WriteString("▀")
			case bottom:
				b.WriteString("▄")
			default:
				b.WriteString(" ")
			}
		}
		b.WriteString("\x1b[0m\n")
	}
	return b.String(), nil
}

func (a *cliApp) cmdShareModels(args []string) int {
	fs := flag.NewFlagSet("share-models", flag.ContinueOnError)
	fs.SetOutput(a.stderr)
	var (
		upstreamFlag, hostFlag, nameFlag, keyEnv, configDirFlag string
		port                                                    int
		allowRemote, newKey, plainFlag                          bool
	)
	fs.StringVar(&upstreamFlag, "url", "", "Address of the model server (default: search this computer)")
	fs.IntVar(&port, "port", defaultSharePort, "Port to listen on")
	fs.StringVar(&hostFlag, "host", "", "Address the phone should use")
	fs.StringVar(&nameFlag, "name", "", "Name shown in Blorple")
	fs.StringVar(&keyEnv, "upstream-key-env", "", "Environment variable with the model server's own key")
	fs.BoolVar(&allowRemote, "allow-remote-upstream", false, "Allow a model server on another computer")
	fs.BoolVar(&newKey, "new-key", false, "Make a new key and certificate; paired phones must pair again")
	fs.BoolVar(&plainFlag, "plain", false, "Plain text output without color or QR code")
	fs.StringVar(&configDirFlag, "config-dir", "", "Config directory override")
	if err := fs.Parse(args); err != nil {
		return 2
	}
	r := a.uiRenderer(plainFlag)
	fail := func(format string, values ...any) int {
		fmt.Fprintln(a.stderr, a.uiStderrRenderer(plainFlag).ErrorLine(fmt.Sprintf(format, values...)))
		return 1
	}
	if port < 1 || port > 65535 {
		return fail("--port must be between 1 and 65535.")
	}
	upstreamKey := ""
	if keyEnv != "" {
		if upstreamKey = strings.TrimSpace(os.Getenv(keyEnv)); upstreamKey == "" {
			return fail("The environment variable %s is empty.", keyEnv)
		}
	}

	client := &http.Client{
		Timeout: 3 * time.Second,
		// A redirect could take the key of the model server elsewhere.
		CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse },
	}
	var upstream *url.URL
	serverName := "Model server"
	if upstreamFlag != "" {
		u, err := parseUpstream(upstreamFlag, allowRemote)
		if err != nil {
			return fail("%v", err)
		}
		if ok, status := modelServerAnswers(client, u.String(), upstreamKey); !ok {
			return fail("No model server answers at %s (HTTP %d).", u, status)
		} else if status == http.StatusUnauthorized {
			return fail("%s needs its own key. Put it in an environment variable and pass --upstream-key-env NAME.", u)
		}
		upstream = u
	} else {
		var tried []string
		for _, candidate := range modelServerPorts {
			base := fmt.Sprintf("http://127.0.0.1:%d", candidate.port)
			tried = append(tried, fmt.Sprintf("%s (%d)", candidate.name, candidate.port))
			if ok, status := modelServerAnswers(client, base, upstreamKey); ok && status == http.StatusOK {
				upstream, _ = url.Parse(base)
				serverName = candidate.name
				break
			}
		}
		if upstream == nil {
			fail("No model server is running on this computer.")
			fmt.Fprintf(a.stderr, "Looked for %s.\nStart Ollama, or start the server in LM Studio (Developer tab), then run this again.\nAnother address: blorple share-models --url http://127.0.0.1:PORT\n", strings.Join(tried, ", "))
			return 1
		}
	}

	id, err := loadShareIdentity(a.resolveConfigDir(configDirFlag), newKey)
	if err != nil {
		return fail("%v", err)
	}
	addresses := lanAddresses()
	host := strings.TrimSpace(hostFlag)
	if host == "" {
		if len(addresses) == 0 {
			return fail("This computer is not on a local network. Connect it, or pass --host ADDRESS.")
		}
		host = addresses[0]
	}
	name := strings.TrimSpace(nameFlag)
	if name == "" {
		name, _ = os.Hostname()
	}
	if name == "" {
		name = "Computer"
	}

	listener, err := net.Listen("tcp4", fmt.Sprintf("0.0.0.0:%d", port))
	if err != nil {
		return fail("Port %d is taken. Try --port %d.", port, port+1)
	}
	link := buildShareLink(host, port, id, name)
	fmt.Fprintln(a.stdout, r.SuccessLine(fmt.Sprintf("Sharing %s (%s) as %q.", serverName, upstream.Host, name)))
	fmt.Fprintf(a.stdout, "%shttps://%s\n", r.Muted("Address:     "), net.JoinHostPort(host, strconv.Itoa(port)))
	if len(addresses) > 1 {
		fmt.Fprintf(a.stdout, "%s%s\n", r.Muted("Also on:     "), strings.Join(addresses, ", "))
	}
	fmt.Fprintf(a.stdout, "%s%s\n\n", r.Muted("Fingerprint: "), id.fingerprint[:16])
	fmt.Fprintln(a.stdout, "In Blorple: Settings > Providers > Computers > Scan a code.")
	if r.Level != ui.ColorNone {
		if picture, qrErr := renderQR(link); qrErr == nil {
			fmt.Fprintf(a.stdout, "\n%s\n", picture)
		}
	}
	fmt.Fprintf(a.stdout, "Or paste this link:\n%s\n\n", link)
	fmt.Fprintln(a.stdout, r.WarnLine("Anyone who has this code can use your models. Stop with Ctrl+C."))

	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	handler := newShareHandler(upstream, id.key, upstreamKey, func(format string, values ...any) {
		fmt.Fprintf(a.stdout, format+"\n", values...)
	})
	if err := serveShare(ctx, listener, id, handler); err != nil {
		return fail("%v", err)
	}
	fmt.Fprintln(a.stdout, "Stopped sharing.")
	return 0
}

// serveShare serves handler over TLS until ctx ends.
func serveShare(ctx context.Context, listener net.Listener, id *shareIdentity, handler http.Handler) error {
	server := &http.Server{
		Handler:           handler,
		ReadHeaderTimeout: 10 * time.Second,
		IdleTimeout:       2 * time.Minute,
		// A scan of the port ends in a broken handshake; that is not news.
		ErrorLog: log.New(io.Discard, "", 0),
		TLSConfig: &tls.Config{
			MinVersion:   tls.VersionTLS12,
			Certificates: []tls.Certificate{id.certificate},
		},
	}
	done := make(chan error, 1)
	go func() { done <- server.ServeTLS(listener, "", "") }()
	select {
	case err := <-done:
		return err
	case <-ctx.Done():
		grace, cancel := context.WithTimeout(context.Background(), 2*time.Second)
		defer cancel()
		if server.Shutdown(grace) != nil {
			_ = server.Close()
		}
		<-done
		return nil
	}
}
