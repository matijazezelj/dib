# CLAUDE.md — AI Assistant Context for DIB

## Project Overview
DIB (Database in a Box) is a one-command containerized database platform. It provides multiple database engines, web UIs, monitoring dashboards, and automation — all via Docker Compose.

## Architecture
- Per-component `compose.yaml` files in subdirectories (not one monolithic file)
- Shared Docker network: `dib-network`
- All containers prefixed with `dib-` (e.g., `dib-postgres`, `dib-mariadb`)
- Single root `.env` file, referenced via `--env-file $(CURDIR)/.env`
- Makefile is the primary automation entry point

## Databases
- PostgreSQL 17 (`postgres/`)
- MariaDB 11 (`mariadb/`)
- Redis 7 (`redis/`)
- ClickHouse 24 (`clickhouse/`)
- FerretDB 1 (`ferretdb/`) — MongoDB-compatible, uses PostgreSQL as backend

## Web UIs
- CloudBeaver (`cloudbeaver/`) — universal UI for all databases
- pgAdmin 4 (`pgadmin/`) — PostgreSQL-specific
- phpMyAdmin (`phpmyadmin/`) — MariaDB-specific
- RedisInsight (`redisinsight/`) — Redis-specific
- Mongo Express (`mongo-express/`) — FerretDB/MongoDB-specific
- ClickHouse Play UI — built into ClickHouse at port 8123/play

## Monitoring
- Prometheus scrapes exporters for all databases
- Grafana dashboards on port 3002 (avoids conflict with SIB=3000, NIB=3001)
- Exporters: postgres-exporter, mysqld-exporter, redis-exporter, clickhouse-exporter

## Conventions
- YAML: 2-space indentation
- Shell scripts: `#!/usr/bin/env bash` + `set -euo pipefail`
- Makefile targets have `## description` comments for `make help`
- Container security: `read_only`, `cap_drop: [ALL]`, `no-new-privileges`, health checks
- Part of the in-a-Box family (SIB, OIB, NIB, AIB, SIB-K8s)

## Key Commands
```bash
make install           # Full stack deployment
make install-postgres  # Single database
make health            # Health check all services
make demo              # Seed sample data
make connection-strings # Print connection URIs
make backup            # Backup all databases
make open              # Open CloudBeaver
make open-grafana      # Open Grafana dashboards
```
