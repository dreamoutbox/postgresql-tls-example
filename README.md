# PostgreSQL 18 TLS Example with Docker Compose

A minimal setup running PostgreSQL 18 (`postgres:18-alpine`) with strict TLS 1.3, local mounted configuration files, and scripts to generate certificates, manage the container, and test TLS enforcement with `psql`.

## Project Layout

- `docker-compose.yml` — PostgreSQL 18 service mounting local configs, certs, and a persistent `pgdata` volume at `/var/lib/postgresql`.
- `config/postgresql.conf` — Server configuration enabling `ssl = on`, `TLSv1.3` minimum protocol, `scram-sha-256`, and `log_connections = on`.
- `config/pg_hba.conf` — HBA rules requiring `hostssl` with `scram-sha-256` and rejecting `hostnossl` on all TCP interfaces.
- `scripts/container-entrypoint.sh` — Copies mounted certs inside the container with `postgres:postgres` ownership and `0600` key permissions before starting PostgreSQL.
- `scripts/generate-certs.sh` — Generates a local ECDSA P-256 CA and a CA-signed server certificate with SANs (`localhost`, `postgres`, `127.0.0.1`, `::1`).
- `scripts/start.sh` — Validates certs exist and starts the container (`up -d --wait`).
- `scripts/stop.sh` — Stops the container (`--clean` also removes the `pgdata` volume).
- `scripts/test-tls.sh` — Tests `psql` with `sslmode=verify-full` (expects `TLSv1.3`) and `sslmode=disable` (expects rejection).

## Usage

1. Optionally copy `.env.example` to `.env` to customize credentials or port:

   ```bash
   cp .env.example .env
   ```

2. Generate the local CA and server certificates (saved in `certs/`, git-ignored):

   ```bash
   ./scripts/generate-certs.sh
   ```

3. Start PostgreSQL 18:

   ```bash
   ./scripts/start.sh
   ```

4. Run the TLS verification script:

   ```bash
   ./scripts/test-tls.sh
   ```

5. Inspect the active server configuration inside the container:

   ```bash
   docker compose exec -T postgres psql -U postgres -d appdb -c "SHOW config_file; SHOW hba_file; SHOW ssl; SHOW ssl_min_protocol_version;"
   ```

6. Stop the server (add `--clean` to remove the `pgdata` volume):

   ```bash
   ./scripts/stop.sh
   ```
