set -euo pipefail
ROOT="${1:?out dir}"
mkdir -p "$ROOT/certs"
# 2. self-signed CA + server cert valid for the in-cluster service names
openssl req -x509 -newkey rsa:2048 -nodes -keyout "$ROOT/certs/ca.key" \
    -out "$ROOT/certs/ca.crt" -days 3650 -subj "/CN=kubevela-auth-test-ca"
openssl req -new -newkey rsa:2048 -nodes -keyout "$ROOT/certs/server.key" \
    -out "$ROOT/certs/server.csr" \
    -subj "/CN=*.kubevela-auth-test.svc.cluster.local" \
    -addext "subjectAltName=DNS:zot.kubevela-auth-test.svc.cluster.local,DNS:chartmuseum.kubevela-auth-test.svc.cluster.local,DNS:chartmuseum-bearer.kubevela-auth-test.svc.cluster.local"
openssl x509 -req -in "$ROOT/certs/server.csr" -CA "$ROOT/certs/ca.crt" -CAkey "$ROOT/certs/ca.key" \
    -CAcreateserial -out "$ROOT/certs/server.crt" -days 3650 \
    -extfile <(printf "subjectAltName=DNS:zot.kubevela-auth-test.svc.cluster.local,DNS:chartmuseum.kubevela-auth-test.svc.cluster.local,DNS:chartmuseum-bearer.kubevela-auth-test.svc.cluster.local")
rm -f "$ROOT/certs/server.csr" "$ROOT/certs/ca.srl" "$ROOT/certs/ca.key"
