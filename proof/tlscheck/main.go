// Serves HTTPS with <dir>/server.crt and <dir>/server.key, then fetches from it
// the way a Go client that trusts only <dir>/ca.crt does (crypto/tls, net/http,
// which is what Helm's HTTP getter uses). Exit code 0 when the fetch works.
package main

import (
	"context"
	"crypto/tls"
	"crypto/x509"
	"fmt"
	"net"
	"net/http"
	"os"
	"path/filepath"
	"time"
)

func main() {
	dir := os.Args[1]
	host := "chartmuseum.kubevela-auth-test.svc.cluster.local"
	if len(os.Args) > 2 {
		host = os.Args[2]
	}
	pair, err := tls.LoadX509KeyPair(filepath.Join(dir, "server.crt"), filepath.Join(dir, "server.key"))
	if err != nil {
		fmt.Println("load:", err)
		os.Exit(2)
	}
	ln, err := tls.Listen("tcp", "127.0.0.1:0", &tls.Config{Certificates: []tls.Certificate{pair}})
	if err != nil {
		fmt.Println("listen:", err)
		os.Exit(2)
	}
	srv := &http.Server{Handler: http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) { fmt.Fprintln(w, "ok") }), ErrorLog: nil}
	go func() { _ = srv.Serve(ln) }()

	ca, err := os.ReadFile(filepath.Join(dir, "ca.crt"))
	if err != nil {
		fmt.Println("ca:", err)
		os.Exit(2)
	}
	pool := x509.NewCertPool()
	pool.AppendCertsFromPEM(ca)
	client := &http.Client{Timeout: 10 * time.Second, Transport: &http.Transport{
		TLSClientConfig: &tls.Config{RootCAs: pool},
		DialContext: func(ctx context.Context, network, _ string) (net.Conn, error) {
			return (&net.Dialer{}).DialContext(ctx, network, ln.Addr().String())
		},
	}}
	now := time.Now().UTC().Format(time.RFC3339)
	resp, err := client.Get("https://" + host + ":8080/index.yaml")
	if err != nil {
		fmt.Printf("%s  %-9s FAIL  %v\n", now, filepath.Base(dir), err)
		os.Exit(1)
	}
	_ = resp.Body.Close()
	fmt.Printf("%s  %-9s OK    HTTP %d\n", now, filepath.Base(dir), resp.StatusCode)
}
