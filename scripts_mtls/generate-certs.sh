#!/usr/bin/env bash
# Generate a local ECDSA P-256 CA, server certificate, and client certificate
# for the PostgreSQL mTLS service (postgres_mtls).
# Usage: ./scripts_mtls/generate-certs.sh [--force]

set -euo pipefail

SHARED_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../script_shared" && pwd)"
# shellcheck source=script_shared/common.sh
source "${SHARED_DIR}/common.sh"
# shellcheck source=script_shared/certs.sh
source "${SHARED_DIR}/certs.sh"

load_env
CERT_DIR="${PROJECT_DIR}/certs_mtls"

FORCE=false
if [[ "${1:-}" == "--force" ]]; then
    FORCE=true
elif [[ -n "${1:-}" ]]; then
    echo "Usage: $0 [--force]" >&2
    exit 1
fi

if [[ "${FORCE}" == false && -f "${CERT_DIR}/server.crt" && -f "${CERT_DIR}/client.crt" ]]; then
    echo "mTLS certificates already exist in certs_mtls/. Pass --force to regenerate."
    exit 0
fi

STAGING_DIR="$(mktemp -d)"
cleanup() {
    rm -rf "${STAGING_DIR}"
}
trap cleanup EXIT

mkdir -p "${CERT_DIR}"

generate_ca "${STAGING_DIR}" "Postgres Local Dev mTLS CA"
generate_server_cert "${STAGING_DIR}" "DNS:localhost,DNS:postgres_mtls,IP:127.0.0.1,IP:::1"
generate_client_cert "${STAGING_DIR}" "${POSTGRES_USER}"

install_cert_pair "${STAGING_DIR}" "${CERT_DIR}" "ca"
install_cert_pair "${STAGING_DIR}" "${CERT_DIR}" "server"
install_cert_pair "${STAGING_DIR}" "${CERT_DIR}" "client"

echo "Generated mTLS certificates in certs_mtls/ (ca, server, client for CN=${POSTGRES_USER})."
