#!/usr/bin/env bash
# Shared Docker Compose lifecycle helpers scoped to a single service.

# Start a single Compose service and wait until its healthcheck passes.
# Params:
#   $1 - service name in docker-compose.yml
# Example: compose_start_service "postgres"
compose_start_service() {
    local service="$1"
    docker compose -f "${COMPOSE_FILE}" up -d --wait "${service}"
}

# Stop and remove a single Compose service, optionally removing its named volume.
# Uses `rm -sf` instead of `down` so stopping one service never stops its sibling.
# Params:
#   $1 - service name in docker-compose.yml
#   $2 - Compose volume name defined under top-level `volumes:`
#   $3 - optional flag ("--clean" to also delete the named volume)
# Example: compose_stop_service "postgres_mtls" "pgdata_mtls" "${1:-}"
compose_stop_service() {
    local service="$1"
    local volume_name="$2"
    local flag="${3:-}"

    if [[ -n "${flag}" && "${flag}" != "--clean" ]]; then
        echo "Usage: $0 [--clean]" >&2
        exit 1
    fi

    docker compose -f "${COMPOSE_FILE}" rm -sf "${service}"

    if [[ "${flag}" != "--clean" ]]; then
        return 0
    fi

    local project_name
    project_name="${COMPOSE_PROJECT_NAME:-$(basename "${PROJECT_DIR}" | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9_-')}"

    docker volume ls -q \
        --filter "label=com.docker.compose.project=${project_name}" \
        --filter "label=com.docker.compose.volume=${volume_name}" \
        | xargs -r docker volume rm
}
