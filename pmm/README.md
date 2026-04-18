# PMM + PostgreSQL Docker Compose

This repository contains a Docker Compose setup for:

- PostgreSQL community server
- Percona PMM server
- Percona PMM client agent
- pgAdmin web interface

## Services

### postgres
- Image: `postgres:15`
- Container name: `postgresdb_postgres`
- Database: `testdb`
- DB user: `postgresdb`
- DB password: `postgresdb123`
- Init script: `./init-postgres.sql`
- Enabled monitor settings:
  - `shared_preload_libraries=pg_stat_statements`
  - `track_activity_query_size=2048`
  - `logging_collector=on`
  - `log_min_duration_statement=1000`
  - `log_line_prefix='%m [%p] %q%u@%d '
  - `log_statement=none`

### pmm-server
- Image: `percona/pmm-server:2`
- Container name: `postgresdb_pmm_server`
- Purpose: stores metrics, dashboards, and PMM UI

### pmm-client
- Image: `percona/pmm-client:2`
- Container name: `postgresdb_pmm_client`
- Purpose: registers Postgres with PMM and sends metrics to `pmm-server`

### pgadmin
- Image: `dpage/pgadmin4:latest`
- Container name: `postgresdb_pgadmin`
- Purpose: web-based PostgreSQL administration tool

## Architecture and service connections

This stack uses a Docker network named `postgresdb_network` so containers can reach each other by service/container name.

- `postgresdb_postgres` is the PostgreSQL server container.
- `pmm-client` connects to PostgreSQL using `postgresdb_postgres:5432` and collects metrics.
- `pmm-client` sends metrics to `pmm-server` via `http://pmm-server:80`.
- `pmm-server` stores monitoring data and serves the PMM web UI on host port `80`.
- `pgadmin` connects to Postgres using the same internal host `postgresdb_postgres` and can manage the `testdb` database.

Service connection flow:

1. `pmm-client` registers with `pmm-server` using `PMM_SERVER`.
2. `pmm-client` monitors `postgresdb_postgres` and sends data to `pmm-server`.
3. `pgadmin` connects to `postgresdb_postgres` for database management.

## Docker Compose Commands

Start all services:

```bash
docker-compose up -d
```

Stop all services:

```bash
docker-compose down
```

## Environment configuration

This project uses a `.env` file to store service credentials and connection settings. Update `.env` before starting the stack if you want to customize users/passwords.

## Endpoints

| Service | URL | Notes |
|---|---|---|
| PMM UI | `http://localhost` | Percona PMM web interface on host port 80 |
| pgAdmin | `http://localhost:5050` | PostgreSQL web UI |
| PostgreSQL internal host | `postgresdb_postgres:5432` | Docker network hostname for clients/services |
| PMM internal host | `http://pmm-server:80` | Used by `pmm-client` inside the container |

## Credentials

| Service | Username | Password |
|---|---|---|
| PMM UI | `admin` | `admin` |
| PostgreSQL | `postgresdb` | `postgresdb123` |
| pgAdmin | `admin@admin.com` | `admin` |

## Notes

- `pmm-client` uses environment variable `PMM_SERVER=http://admin:admin@pmm-server` to register with the PMM server.
- `pmm-client` adds the PostgreSQL service using the container name `postgresdb_postgres`.
- All services share the `postgresdb_network` Docker network.
- Persistent data is stored in Docker volumes: `postgres_data`, `pmm_data`, and `pgadmin_data`.
- Postgres runs with monitoring-friendly settings and executes `./init-postgres.sql` on first deploy.

## Monitoring configuration for the target database

To monitor the PostgreSQL database, the `pmm-client` must register the target DB against PMM using the correct host, port, credentials, and service name. In this compose setup, the client command is:

```bash
pmm-admin add postgres --username=postgresdb --password=postgresdb123 --host=postgresdb_postgres --port=5432 --service-name=postgresdb_postgres
```

If you change the database name or user, update both:

- PostgreSQL environment variables in `services.postgres.environment`
- the `pmm-admin add postgres ...` command in `services.pmm-client.entrypoint`

Use `postgresdb_postgres` as the internal Docker host so PMM connects to the running Postgres container, not to an external host.
