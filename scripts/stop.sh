#!/usr/bin/env bash
# Stop the postgres service. Pass --clean to also remove the pgdata volume.

set -euo pipefail

SHARED_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../script_shared" && pwd)"
# shellcheck source=script_shared/common.sh
source "${SHARED_DIR}/common.sh"
# shellcheck source=script_shared/compose.sh
source "${SHARED_DIR}/compose.sh"

compose_stop_service "postgres" "pgdata" "${1:-}"
