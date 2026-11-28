#!/usr/bin/env bash
# Start the PostgreSQL 18 container and wait until it passes its healthcheck.

set -euo pipefail

# shellcheck source=scripts/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

require_certs
docker compose -f "${COMPOSE_FILE}" up -d --wait
