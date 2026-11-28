# PostgreSQL 18 TLS & mTLS Examples with Docker Compose

Two side-by-side PostgreSQL 18 (`postgres:18-alpine`) services using TLS 1.3, local mounted configuration files, and shared shell helpers:

1. `postgres` (Server TLS + `scram-sha-256`, default port `5432`): `config/`, `scripts/`, `certs/`
2. `postgres_mtls` (Mutual TLS + `cert` auth, default port `5434`): `config_mtls/`, `scripts_mtls/`, `certs_mtls/`

## Project Layout

- `docker-compose.yml` — Defines `postgres` and `postgres_mtls` with persistent volumes (`pgdata`, `pgdata_mtls`) mounted at `/var/lib/postgresql`.
- `script_shared/` — Shared container entrypoint (`container-entrypoint.sh`), environment/validation (`common.sh`), OpenSSL CA/server/client cert helpers (`certs.sh`), per-service Compose lifecycle (`compose.sh`), and `psql` test assertions (`test_helpers.sh`).
- `config/` & `scripts/` — Server-TLS config (`hostssl ... scram-sha-256`) and scripts.
- `config_mtls/` & `scripts_mtls/` — Mutual-TLS config (`hostssl ... cert`) and scripts.

## Usage

Optionally copy `.env.example` to `.env` to customize ports or credentials:

```bash
cp .env.example .env
```

### Server TLS (`postgres` on port 5432)

```bash
./scripts/generate-certs.sh
./scripts/start.sh
./scripts/test-tls.sh
./scripts/stop.sh
```

### Mutual TLS (`postgres_mtls` on port 5434)

```bash
./scripts_mtls/generate-certs.sh
./scripts_mtls/start.sh
./scripts_mtls/test-tls.sh
./scripts_mtls/stop.sh
```

Inspect active config inside either container:

```bash
docker compose exec -T postgres psql -U postgres -d appdb -c "SHOW config_file; SHOW hba_file; SHOW ssl; SHOW ssl_min_protocol_version;"
docker compose exec -T postgres_mtls psql -U postgres -d appdb -c "SHOW config_file; SHOW hba_file; SHOW ssl; SHOW ssl_ca_file; SHOW ssl_min_protocol_version;"
```

## TLS vs. mTLS Config Differences

- `config/postgresql.conf` and `config_mtls/postgresql.conf` have identical key-value settings. `ssl_ca_file` is unused in server-only TLS (where the client verifies the server via `sslrootcert`) and is only required in mTLS so PostgreSQL can verify incoming client certificates.
- The behavioral difference between TLS and mTLS is in `pg_hba.conf`:
  - `config/pg_hba.conf` uses `hostssl ... scram-sha-256` (TLS encryption + password authentication).
  - `config_mtls/pg_hba.conf` uses `hostssl ... cert` (validates the client certificate against `ssl_ca_file` and matches its `CN` to the database username).
