#!/bin/sh
# Stage TLS certificates with postgres ownership and strict permissions before
# handing off to the official PostgreSQL entrypoint.
#
# PostgreSQL refuses to load server.key unless it is owned by postgres (uid 70
# in Alpine) or root with mode 0600, so bind-mounting host-owned keys directly
# fails startup.

set -eu

SRC_DIR="/etc/postgresql/certs-src"
DEST_DIR="/etc/postgresql/certs"

for file in ca.crt server.crt server.key; do
    if [ ! -f "${SRC_DIR}/${file}" ]; then
        echo "ERROR: Missing TLS file ${SRC_DIR}/${file}. Run ./scripts/generate-certs.sh or ./scripts_mtls/generate-certs.sh first." >&2
        exit 1
    fi
done

mkdir -p "${DEST_DIR}"
cp "${SRC_DIR}/ca.crt" "${SRC_DIR}/server.crt" "${SRC_DIR}/server.key" "${DEST_DIR}/"
chown -R postgres:postgres "${DEST_DIR}"
chmod 600 "${DEST_DIR}/server.key"
chmod 644 "${DEST_DIR}/server.crt" "${DEST_DIR}/ca.crt"

exec docker-entrypoint.sh "$@"
