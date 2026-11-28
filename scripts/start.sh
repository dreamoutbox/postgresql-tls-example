#!/usr/bin/env bash
# Start the postgres service and wait until it passes its healthcheck.

set -euo pipefail

SHARED_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../script_shared" && pwd)"
# shellcheck source=script_shared/common.sh
source "${SHARED_DIR}/common.sh"
# shellcheck source=script_shared/compose.sh
source "${SHARED_DIR}/compose.sh"

require_files "${PROJECT_DIR}/certs" "./scripts/generate-certs.sh" ca.crt server.crt server.key
compose_start_service "postgres"
