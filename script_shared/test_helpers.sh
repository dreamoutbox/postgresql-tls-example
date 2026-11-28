#!/usr/bin/env bash
# Shared psql assertion helpers for TLS and mTLS verification scripts.

# Assert that a psql connection succeeds over TLS 1.3 and matches an extra regex.
# Params:
#   $1 - libpq connection string
#   $2 - password (empty string for passwordless auth such as mTLS cert auth)
#   $3 - extended regex that must match pg_stat_ssl output
#   $4 - human-readable test label
# Example: assert_tls_connection "${CONN}" "${POSTGRES_PASSWORD}" "TLSv1.3" "TLS 1.3 verify-full"
assert_tls_connection() {
    local conninfo="$1"
    local password="$2"
    local extra_regex="$3"
    local label="$4"

    local query
    query="SELECT
        current_setting('server_version') AS pg_version,
        ssl,
        version AS tls_version,
        cipher,
        bits,
        client_dn
    FROM pg_stat_ssl
    WHERE pid = pg_backend_pid();"

    local output
    if output="$(
        PGPASSWORD="${password}" psql "${conninfo}" \
            -w \
            -v ON_ERROR_STOP=1 \
            -c "${query}" 2>&1
    )"; then
        echo "${output}"
        if echo "${output}" | grep -q "TLSv1.3" \
            && echo "${output}" | grep -qE "\bt\b" \
            && echo "${output}" | grep -qE "${extra_regex}"; then
            echo "PASS: ${label}."
            return 0
        fi
        echo "FAIL: ${label} connected, but pg_stat_ssl output did not match expected criteria." >&2
        return 1
    fi

    echo "${output}" >&2
    echo "FAIL: ${label} failed to connect." >&2
    return 1
}

# Assert that a psql connection is rejected with an expected error message.
# Sets HOME=/nonexistent so libpq cannot silently pick up ~/.postgresql/ certs.
# Params:
#   $1 - libpq connection string
#   $2 - password (or empty string)
#   $3 - extended regex expected in stderr
#   $4 - human-readable test label
# Example: assert_connection_rejected "${CONN}" "" "no encryption|pg_hba\.conf" "Unencrypted rejected"
assert_connection_rejected() {
    local conninfo="$1"
    local password="$2"
    local err_regex="$3"
    local label="$4"

    local output
    if output="$(HOME=/nonexistent PGPASSWORD="${password}" psql "${conninfo}" -w -c "SELECT 1;" 2>&1)"; then
        echo "${output}" >&2
        echo "FAIL: ${label} succeeded when it should have been rejected." >&2
        return 1
    fi

    if echo "${output}" | grep -qiE "${err_regex}"; then
        echo "PASS: ${label} (${output})."
        return 0
    fi

    echo "FAIL: ${label} failed, but with unexpected error: ${output}" >&2
    return 1
}
