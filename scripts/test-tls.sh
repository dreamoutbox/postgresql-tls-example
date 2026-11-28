#!/usr/bin/env bash
# Verify that PostgreSQL accepts TLS 1.3 connections with sslmode=verify-full
# and rejects unencrypted connections (sslmode=disable).

set -euo pipefail

# shellcheck source=scripts/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

load_env
require_certs

if ! command -v psql >/dev/null 2>&1; then
    echo "ERROR: psql is not installed or not in PATH." >&2
    exit 1
fi

FAILED=0

echo "Test 1: Connecting with sslmode=verify-full..."
TLS_CONNINFO="host=${POSTGRES_HOST} port=${POSTGRES_PORT} dbname=${POSTGRES_DB} user=${POSTGRES_USER} sslmode=verify-full sslrootcert=${CERT_DIR}/ca.crt"
if TLS_OUTPUT="$(PGPASSWORD="${POSTGRES_PASSWORD}" psql "${TLS_CONNINFO}" -v ON_ERROR_STOP=1 -c "SELECT current_setting('server_version') AS pg_version, ssl, version AS tls_version, cipher, bits FROM pg_stat_ssl WHERE pid = pg_backend_pid();" 2>&1)"; then
    echo "${TLS_OUTPUT}"
    if echo "${TLS_OUTPUT}" | grep -q "TLSv1.3" && echo "${TLS_OUTPUT}" | grep -qE "\bt\b"; then
        echo "PASS: Verified TLS 1.3 connection with sslmode=verify-full."
    else
        echo "FAIL: Connected, but expected TLSv1.3 and ssl=t in pg_stat_ssl output." >&2
        FAILED=1
    fi
else
    echo "${TLS_OUTPUT}" >&2
    echo "FAIL: Could not establish TLS connection with sslmode=verify-full." >&2
    FAILED=1
fi

echo ""
echo "Test 2: Verifying sslmode=disable is rejected..."
PLAIN_CONNINFO="host=${POSTGRES_HOST} port=${POSTGRES_PORT} dbname=${POSTGRES_DB} user=${POSTGRES_USER} sslmode=disable"
if PLAIN_OUTPUT="$(PGPASSWORD="${POSTGRES_PASSWORD}" psql "${PLAIN_CONNINFO}" -c "SELECT 1;" 2>&1)"; then
    echo "${PLAIN_OUTPUT}" >&2
    echo "FAIL: Unencrypted connection succeeded when it should have been rejected." >&2
    FAILED=1
else
    if echo "${PLAIN_OUTPUT}" | grep -qiE "no encryption|pg_hba\.conf|rejected"; then
        echo "PASS: Unencrypted connection rejected as expected (${PLAIN_OUTPUT})."
    else
        echo "FAIL: Connection failed, but with an unexpected error: ${PLAIN_OUTPUT}" >&2
        FAILED=1
    fi
fi

exit "${FAILED}"
