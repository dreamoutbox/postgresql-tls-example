#!/usr/bin/env bash
# Verify mTLS enforcement on postgres_mtls:
#   1. Valid client cert + verify-full connects over TLS 1.3 without a password.
#   2. Connection without a client cert is rejected.
#   3. Unencrypted connection (sslmode=disable) is rejected.

set -euo pipefail

SHARED_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../script_shared" && pwd)"
# shellcheck source=script_shared/common.sh
source "${SHARED_DIR}/common.sh"
# shellcheck source=script_shared/test_helpers.sh
source "${SHARED_DIR}/test_helpers.sh"

load_env
require_psql
CERT_DIR="${PROJECT_DIR}/certs_mtls"
require_files "${CERT_DIR}" "./scripts_mtls/generate-certs.sh" \
    ca.crt server.crt server.key client.crt client.key

FAILED=0

echo "Test 1: Connecting with mTLS (sslmode=verify-full + client cert, no password)..."
MTLS_CONN="host=${POSTGRES_HOST}
port=${POSTGRES_MTLS_PORT}
dbname=${POSTGRES_DB}
user=${POSTGRES_USER}
sslmode=verify-full
sslrootcert=${CERT_DIR}/ca.crt
sslcert=${CERT_DIR}/client.crt
sslkey=${CERT_DIR}/client.key"
assert_tls_connection "${MTLS_CONN}" "" "CN=${POSTGRES_USER}" "mTLS TLS 1.3 cert auth (CN=${POSTGRES_USER})" || FAILED=1

echo ""
echo "Test 2: Verifying connection without a client certificate is rejected..."
NO_CERT_CONN="host=${POSTGRES_HOST}
port=${POSTGRES_MTLS_PORT}
dbname=${POSTGRES_DB}
user=${POSTGRES_USER}
sslmode=verify-full
sslrootcert=${CERT_DIR}/ca.crt"
assert_connection_rejected "${NO_CERT_CONN}" "" "valid client certificate|certificate|pg_hba\.conf" "Missing client cert rejected" || FAILED=1

echo ""
echo "Test 3: Verifying sslmode=disable is rejected..."
PLAIN_CONN="host=${POSTGRES_HOST}
port=${POSTGRES_MTLS_PORT}
dbname=${POSTGRES_DB}
user=${POSTGRES_USER}
sslmode=disable"
assert_connection_rejected "${PLAIN_CONN}" "" "no encryption|pg_hba\.conf|rejected" "Unencrypted connection rejected" || FAILED=1

exit "${FAILED}"
