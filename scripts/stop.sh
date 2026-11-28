#!/usr/bin/env bash
# Stop the PostgreSQL 18 container. Pass --clean to also remove the pgdata volume.

set -euo pipefail

# shellcheck source=scripts/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

if [[ "${1:-}" == "--clean" ]]; then
    docker compose -f "${COMPOSE_FILE}" down -v
    exit 0
fi

if [[ -n "${1:-}" ]]; then
    echo "Usage: $0 [--clean]" >&2
    exit 1
fi

docker compose -f "${COMPOSE_FILE}" down
