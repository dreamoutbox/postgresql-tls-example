#!/usr/bin/env bash
# Generate a local ECDSA P-256 root CA and a CA-signed server certificate
# with Subject Alternative Names (SANs) for PostgreSQL TLS.
# Usage: ./scripts/generate-certs.sh [--force]

set -euo pipefail

SHARED_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../script_shared" && pwd)"
# shellcheck source=script_shared/common.sh
source "${SHARED_DIR}/common.sh"
# shellcheck source=script_shared/certs.sh
source "${SHARED_DIR}/certs.sh"

CERT_DIR="${PROJECT_DIR}/certs"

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

generate_ca "${STAGING_DIR}" "Postgres Local Dev CA"
generate_server_cert "${STAGING_DIR}" "DNS:localhost,DNS:postgres,IP:127.0.0.1,IP:::1"

install_cert_pair "${STAGING_DIR}" "${CERT_DIR}" "ca"
install_cert_pair "${STAGING_DIR}" "${CERT_DIR}" "server"

echo "Generated TLS certificates in certs/ (ca.crt, ca.key, server.crt, server.key)."
