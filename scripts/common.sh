#!/usr/bin/env bash
# Shared helper functions and paths for host-side management scripts.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
CERT_DIR="${PROJECT_DIR}/certs"
COMPOSE_FILE="${PROJECT_DIR}/docker-compose.yml"

# Load optional .env overrides and apply safe defaults for connection variables.
# Params: none (reads ${PROJECT_DIR}/.env if present)
# Example: load_env
load_env() {
    if [[ -f "${PROJECT_DIR}/.env" ]]; then
        set -a
        # shellcheck disable=SC1091
        source "${PROJECT_DIR}/.env"
        set +a
    fi

    POSTGRES_HOST="${POSTGRES_HOST:-localhost}"
    POSTGRES_PORT="${POSTGRES_PORT:-5432}"
    POSTGRES_USER="${POSTGRES_USER:-postgres}"
    POSTGRES_PASSWORD="${POSTGRES_PASSWORD:-changeme}"
    POSTGRES_DB="${POSTGRES_DB:-appdb}"
}

# Verify that all required TLS certificate and key files exist in CERT_DIR.
# Params: none (inspects ${CERT_DIR})
# Example: require_certs
require_certs() {
    local file
    for file in ca.crt server.crt server.key; do
        if [[ ! -f "${CERT_DIR}/${file}" ]]; then
            echo "ERROR: Missing ${CERT_DIR}/${file}. Run ./scripts/generate-certs.sh first." >&2
            exit 1
        fi
    done
}
