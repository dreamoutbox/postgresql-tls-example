#!/usr/bin/env bash
# Generate a local ECDSA P-256 root CA and a CA-signed server certificate
# with Subject Alternative Names (SANs) for PostgreSQL TLS.
# Usage: ./scripts/generate-certs.sh [--force]

set -euo pipefail

# shellcheck source=scripts/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

FORCE=false
if [[ "${1:-}" == "--force" ]]; then
    FORCE=true
elif [[ -n "${1:-}" ]]; then
    echo "Usage: $0 [--force]" >&2
    exit 1
fi

if [[ "${FORCE}" == false && -f "${CERT_DIR}/server.crt" ]]; then
    echo "Certificates already exist in certs/. Pass --force to regenerate."
    exit 0
fi

STAGING_DIR="$(mktemp -d)"
cleanup() {
    rm -rf "${STAGING_DIR}"
}
trap cleanup EXIT

mkdir -p "${CERT_DIR}"

# Generate self-signed Root CA (ECDSA P-256).
openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 \
    -out "${STAGING_DIR}/ca.key" >/dev/null 2>&1

cat > "${STAGING_DIR}/ca.ext" <<'EOF'
[req]
distinguished_name = dn
x509_extensions = v3_ca
prompt = no

[dn]
CN = Postgres Local Dev CA

[v3_ca]
basicConstraints = critical,CA:TRUE
keyUsage = critical,keyCertSign,cRLSign
subjectKeyIdentifier = hash
EOF

openssl req -new -x509 -days 3650 \
    -key "${STAGING_DIR}/ca.key" \
    -config "${STAGING_DIR}/ca.ext" \
    -out "${STAGING_DIR}/ca.crt"

# Generate server private key, CSR, and CA-signed certificate with SANs.
openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 \
    -out "${STAGING_DIR}/server.key" >/dev/null 2>&1

openssl req -new \
    -key "${STAGING_DIR}/server.key" \
    -subj "/CN=localhost" \
    -out "${STAGING_DIR}/server.csr"

cat > "${STAGING_DIR}/server.ext" <<'EOF'
basicConstraints = CA:FALSE
keyUsage = critical,digitalSignature,keyEncipherment
extendedKeyUsage = serverAuth
subjectAltName = DNS:localhost,DNS:postgres,IP:127.0.0.1,IP:::1
EOF

openssl x509 -req -days 365 \
    -in "${STAGING_DIR}/server.csr" \
    -CA "${STAGING_DIR}/ca.crt" \
    -CAkey "${STAGING_DIR}/ca.key" \
    -CAcreateserial \
    -extfile "${STAGING_DIR}/server.ext" \
    -out "${STAGING_DIR}/server.crt" >/dev/null 2>&1

openssl verify -CAfile "${STAGING_DIR}/ca.crt" "${STAGING_DIR}/server.crt"

install -m 600 "${STAGING_DIR}/ca.key" "${CERT_DIR}/ca.key"
install -m 644 "${STAGING_DIR}/ca.crt" "${CERT_DIR}/ca.crt"
install -m 600 "${STAGING_DIR}/server.key" "${CERT_DIR}/server.key"
install -m 644 "${STAGING_DIR}/server.crt" "${CERT_DIR}/server.crt"

echo "Generated TLS certificates in certs/ (ca.crt, ca.key, server.crt, server.key)."
