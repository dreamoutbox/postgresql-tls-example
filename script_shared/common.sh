#!/usr/bin/env bash
# Shared paths and environment/validation helpers for TLS and mTLS host scripts.

SHARED_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SHARED_DIR}/.." && pwd)"
COMPOSE_FILE="${PROJECT_DIR}/docker-compose.yml"

# Load optional .env overrides and apply defaults for connection variables.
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
    POSTGRES_MTLS_PORT="${POSTGRES_MTLS_PORT:-5434}"
    POSTGRES_USER="${POSTGRES_USER:-postgres}"
    POSTGRES_PASSWORD="${POSTGRES_PASSWORD:-changeme}"
    POSTGRES_DB="${POSTGRES_DB:-appdb}"
}

# Verify that all required files exist in a target directory.
# Params:
#   $1 - directory path to inspect
#   $2 - command hint shown in the error message when a file is missing
#   $@ - filenames expected inside $1
# Example: require_files "${PROJECT_DIR}/certs" "./scripts/generate-certs.sh" ca.crt server.crt server.key
require_files() {
    local dir="$1"
    local hint_cmd="$2"
    shift 2

    local file
    for file in "$@"; do
        if [[ ! -f "${dir}/${file}" ]]; then
            echo "ERROR: Missing ${dir}/${file}. Run ${hint_cmd} first." >&2
            exit 1
        fi
    done
}

# Verify that the psql client binary is available in PATH.
# Params: none
# Example: require_psql
require_psql() {
    if ! command -v psql >/dev/null 2>&1; then
        echo "ERROR: psql is not installed or not in PATH." >&2
        exit 1
    fi
}
