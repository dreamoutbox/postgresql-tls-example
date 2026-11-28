#!/usr/bin/env bash
# Shared OpenSSL certificate generation helpers for local TLS and mTLS setups.

# Generate a self-signed ECDSA P-256 Root CA in a staging directory.
# Params:
#   $1 - staging directory path
#   $2 - Common Name (CN) for the CA certificate
# Example: generate_ca "${STAGING_DIR}" "Postgres Local Dev CA"
generate_ca() {
    local staging_dir="$1"
    local ca_cn="$2"

    openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 \
        -out "${staging_dir}/ca.key" >/dev/null 2>&1

    cat > "${staging_dir}/ca.ext" <<EOF
[req]
distinguished_name = dn
x509_extensions = v3_ca
prompt = no

[dn]
CN = ${ca_cn}

[v3_ca]
basicConstraints = critical,CA:TRUE
keyUsage = critical,keyCertSign,cRLSign
subjectKeyIdentifier = hash
EOF

    openssl req -new -x509 -days 3650 \
        -key "${staging_dir}/ca.key" \
        -config "${staging_dir}/ca.ext" \
        -out "${staging_dir}/ca.crt"
}

# Generate a CA-signed ECDSA P-256 server certificate with SANs.
# Params:
#   $1 - staging directory containing ca.crt and ca.key
#   $2 - comma-separated Subject Alternative Names (e.g. DNS:localhost,IP:127.0.0.1)
# Example: generate_server_cert "${STAGING_DIR}" "DNS:localhost,DNS:postgres,IP:127.0.0.1,IP:::1"
generate_server_cert() {
    local staging_dir="$1"
    local san_list="$2"

    openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 \
        -out "${staging_dir}/server.key" >/dev/null 2>&1

    openssl req -new \
        -key "${staging_dir}/server.key" \
        -subj "/CN=localhost" \
        -out "${staging_dir}/server.csr"

    cat > "${staging_dir}/server.ext" <<EOF
basicConstraints = CA:FALSE
keyUsage = critical,digitalSignature,keyEncipherment
extendedKeyUsage = serverAuth
subjectAltName = ${san_list}
EOF

    openssl x509 -req -days 365 \
        -in "${staging_dir}/server.csr" \
        -CA "${staging_dir}/ca.crt" \
        -CAkey "${staging_dir}/ca.key" \
        -CAcreateserial \
        -extfile "${staging_dir}/server.ext" \
        -out "${staging_dir}/server.crt" >/dev/null 2>&1

    openssl verify -CAfile "${staging_dir}/ca.crt" "${staging_dir}/server.crt"
}

# Generate a CA-signed ECDSA P-256 client certificate for mTLS authentication.
# Params:
#   $1 - staging directory containing ca.crt and ca.key
#   $2 - Common Name (CN), must match the PostgreSQL username for cert auth
# Example: generate_client_cert "${STAGING_DIR}" "postgres"
generate_client_cert() {
    local staging_dir="$1"
    local client_cn="$2"

    openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 \
        -out "${staging_dir}/client.key" >/dev/null 2>&1

    openssl req -new \
        -key "${staging_dir}/client.key" \
        -subj "/CN=${client_cn}" \
        -out "${staging_dir}/client.csr"

    cat > "${staging_dir}/client.ext" <<'EOF'
basicConstraints = CA:FALSE
keyUsage = critical,digitalSignature
extendedKeyUsage = clientAuth
EOF

    openssl x509 -req -days 365 \
        -in "${staging_dir}/client.csr" \
        -CA "${staging_dir}/ca.crt" \
        -CAkey "${staging_dir}/ca.key" \
        -CAcreateserial \
        -extfile "${staging_dir}/client.ext" \
        -out "${staging_dir}/client.crt" >/dev/null 2>&1

    openssl verify -CAfile "${staging_dir}/ca.crt" "${staging_dir}/client.crt"
}

# Install a private key (0600) and certificate (0644) from staging to target dir.
# Params:
#   $1 - staging directory path
#   $2 - destination directory path
#   $3 - base filename without extension (e.g. ca, server, client)
# Example: install_cert_pair "${STAGING_DIR}" "${CERT_DIR}" "server"
install_cert_pair() {
    local staging_dir="$1"
    local dest_dir="$2"
    local name="$3"

    install -m 600 "${staging_dir}/${name}.key" "${dest_dir}/${name}.key"
    install -m 644 "${staging_dir}/${name}.crt" "${dest_dir}/${name}.crt"
}
