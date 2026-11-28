#!/usr/bin/env bash
# Verify that PostgreSQL accepts TLS 1.3 connections with sslmode=verify-full
# and rejects unencrypted connections (sslmode=disable).

set -euo pipefail

SHARED_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../script_shared" && pwd)"
# shellcheck source=script_shared/common.sh
source "${SHARED_DIR}/common.sh"
# shellcheck source=script_shared/test_helpers.sh
source "${SHARED_DIR}/test_helpers.sh"

load_env
require_psql
CERT_DIR="${PROJECT_DIR}/certs"
require_files "${CERT_DIR}" "./scripts/generate-certs.sh" ca.crt server.crt server.key

FAILED=0

echo "Test 1: Connecting with sslmode=verify-full..."
TLS_CONN="host=${POSTGRES_HOST}
port=${POSTGRES_PORT}
dbname=${POSTGRES_DB}
user=${POSTGRES_USER}
sslmode=verify-full
sslrootcert=${CERT_DIR}/ca.crt"
assert_tls_connection "${TLS_CONN}" "${POSTGRES_PASSWORD}" "TLSv1.3" "TLS 1.3 connection with sslmode=verify-full" || FAILED=1

echo ""
echo "Test 2: Verifying sslmode=disable is rejected..."
PLAIN_CONN="host=${POSTGRES_HOST}
port=${POSTGRES_PORT}
dbname=${POSTGRES_DB}
user=${POSTGRES_USER}
sslmode=disable"
assert_connection_rejected "${PLAIN_CONN}" "${POSTGRES_PASSWORD}" "no encryption|pg_hba\.conf|rejected" "Unencrypted connection rejected" || FAILED=1

exit "${FAILED}"
