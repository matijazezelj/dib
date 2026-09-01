# 🗄️ DIB — Database in a Box

> One-command database platform with WebUIs, monitoring, and automation for developers and future DBAs.

[![CI](https://github.com/matijazezelj/dib/actions/workflows/ci.yml/badge.svg)](https://github.com/matijazezelj/dib/actions/workflows/ci.yml)
[![License](https://img.shields.io/badge/license-Apache%202.0-blue.svg)](LICENSE)

---

## What is DIB?

DIB gives you a fully configured database development environment in minutes. It's part of the **\*-in-a-Box** family alongside [SIB](https://github.com/matijazezelj/sib) (SIEM), [NIB](https://github.com/matijazezelj/nib) (NIDS), [AIB](https://github.com/matijazezelj/aib) (Assets), and [OIB](https://github.com/matijazezelj/oib) (Observability).

**5 databases, 6 WebUIs, full monitoring, zero configuration.**

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                          dib-network                            │
│                                                                 │
│  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌───────┐│
│  │PostgreSQL│ │ MariaDB  │ │  Redis   │ │ClickHouse│ │FerretDB│
│  │  :5432   │ │  :3306   │ │  :6379   │ │:8123/9000│ │ :27017 ││
│  └─────┬────┘ └─────┬────┘ └─────┬────┘ └─────┬────┘ └───┬───┘│
│        │            │            │             │          │     │
│  ┌─────┴────┐ ┌─────┴────┐ ┌────┴─────┐      │    ┌─────┴───┐│
│  │ pgAdmin  │ │phpMyAdmin│ │RedisInsig│  Play UI  │MongoExpr ││
│  │  :5050   │ │  :8080   │ │  :5540   │ :8123/play│  :8081   ││
│  └──────────┘ └──────────┘ └──────────┘           └──────────┘│
│                                                                │
│  ┌──────────────────────────────┐  ┌──────────────────────────┐│
│  │  CloudBeaver (universal UI) │  │     Grafana + Prometheus  ││
│  │          :8978              │  │      :3002     :9090      ││
│  └──────────────────────────────┘  └──────────────────────────┘│
└─────────────────────────────────────────────────────────────────┘
```

## Features

| Category | Details |
|----------|---------|
| **Databases** | PostgreSQL 17 · MariaDB 11 · Redis 7 · ClickHouse 24 · FerretDB 1 |
| **WebUIs** | CloudBeaver (universal) · pgAdmin · phpMyAdmin · RedisInsight · Mongo Express · ClickHouse Play |
| **Monitoring** | Grafana dashboards · Prometheus metrics · Per-database exporters |
| **Automation** | One-command backup/restore · Schema migrations · Data seeding · Connection strings · Health checks |
| **Security** | Read-only containers · Dropped capabilities · No privilege escalation · Health checks |

## Prerequisites

- [Docker](https://docs.docker.com/get-docker/) ≥ 24.0
- [Docker Compose](https://docs.docker.com/compose/install/) ≥ 2.20 (V2, included with Docker Desktop)
- [Make](https://www.gnu.org/software/make/)
- ~4 GB RAM available for Docker

## Quick Start

```bash
# Clone the repository
git clone https://github.com/matijazezelj/dib.git
cd dib

# Install everything (databases + WebUIs + monitoring)
make install

# Check status
make status

# Open CloudBeaver (universal database UI)
make open

# See all available commands
make help
```

That's it. All five databases, six WebUIs, and the monitoring stack are now running.

## Commands Reference

### Core

| Command | Description |
|---------|-------------|
| `make install` | Install all stacks |
| `make start` | Start all stacks |
| `make stop` | Stop all stacks |
| `make restart` | Restart all stacks |
| `make uninstall` | Remove everything (with confirmation) |

### Per-Database

| Command | Description |
|---------|-------------|
| `make install-postgres` | Install PostgreSQL only |
| `make start-postgres` | Start PostgreSQL |
| `make stop-postgres` | Stop PostgreSQL |
| `make logs-postgres` | Tail PostgreSQL logs |
| `make shell-postgres` | Open psql shell |

Replace `postgres` with `mariadb`, `redis`, `clickhouse`, or `ferretdb`.

### Data Management

| Command | Description |
|---------|-------------|
| `make demo` | Seed sample data into all databases |
| `make backup` | Backup all databases |
| `make backup-postgres` | Backup PostgreSQL only |
| `make restore DB=postgres FILE=backups/...` | Restore from backup |
| `make migrate ACTION=up DB=postgres` | Run migrations |

### WebUIs

| Command | URL | Description |
|---------|-----|-------------|
| `make open` | http://localhost:8978 | CloudBeaver (all databases) |
| `make open-pgadmin` | http://localhost:5050 | pgAdmin (PostgreSQL) |
| `make open-phpmyadmin` | http://localhost:8080 | phpMyAdmin (MariaDB) |
| `make open-redisinsight` | http://localhost:5540 | RedisInsight (Redis) |
| `make open-mongo-express` | http://localhost:8081 | Mongo Express (FerretDB) |
| `make open-clickhouse-play` | http://localhost:8123/play | ClickHouse Play UI |
| `make open-grafana` | http://localhost:3002 | Grafana (monitoring) |

### Diagnostics

| Command | Description |
|---------|-------------|
| `make status` | Show all service status and health |
| `make health` | Quick health check |
| `make doctor` | Full diagnostics (Docker, network, ports) |
| `make info` | Show all endpoints and credentials |
| `make connection-strings` | Print connection strings for all languages |
| `make ps` | Show running DIB containers |
| `make check-ports` | Verify port availability |

## Default Credentials

| Service | Username | Password |
|---------|----------|----------|
| PostgreSQL | `postgres` | `postgres` |
| MariaDB | `root` | `root` |
| Redis | — | `redis` |
| ClickHouse | `default` | `clickhouse` |
| pgAdmin | `admin@local.dev` | *(auto-generated on install)* |
| Grafana | `admin` | *(auto-generated on install)* |
| Mongo Express | `admin` | *(auto-generated on install)* |

The three admin consoles print their generated password during `make install`
and store it in `.env`. The database passwords above are still fixed defaults.

> ⚠️ Change all default passwords before any non-local use. See [SECURITY.md](SECURITY.md).

### Network exposure

Every published port binds to `127.0.0.1` by default, databases and admin
consoles alike. Set `BIND_ADDR` in `.env` to expose the stack deliberately —
and change the database passwords above first, since the consoles reach every
database in the stack:

```bash
BIND_ADDR=0.0.0.0     # all interfaces
BIND_ADDR=192.168.1.5 # one interface
```

`GRAFANA_BIND` overrides `BIND_ADDR` for Grafana alone; leave it blank to
follow `BIND_ADDR`.

## Configuration

All settings are in `.env` (auto-created from `.env.example` on first `make install`):

```bash
# Ports
POSTGRES_PORT=5432
MYSQL_PORT=3306
REDIS_PORT=6379
GRAFANA_PORT=3002

# Credentials
POSTGRES_PASSWORD=postgres
MYSQL_ROOT_PASSWORD=root
REDIS_PASSWORD=redis

# Versions
POSTGRES_VERSION=17
MYSQL_VERSION=11
REDIS_VERSION=7-alpine
```

See [.env.example](.env.example) for all available options.

## Project Structure

```
dib/
├── postgres/              # PostgreSQL compose & init scripts
├── mariadb/               # MariaDB compose
├── redis/                 # Redis compose
├── clickhouse/            # ClickHouse compose
├── ferretdb/              # FerretDB compose (MongoDB-compatible)
├── cloudbeaver/           # CloudBeaver WebUI (universal)
├── pgadmin/               # pgAdmin WebUI + server config
├── phpmyadmin/            # phpMyAdmin WebUI
├── redisinsight/          # RedisInsight WebUI
├── mongo-express/         # Mongo Express WebUI
├── prometheus/            # Prometheus config & compose
├── exporters/             # Database metric exporters
├── grafana/               # Grafana compose, dashboards & datasources
│   ├── dashboards/        # Pre-built dashboards (5 JSON files)
│   └── provisioning/      # Auto-provisioned datasources & dashboard config
├── scripts/               # Automation scripts
│   ├── backup.sh          # Database backup
│   ├── restore.sh         # Database restore
│   ├── seed.sh            # Sample data seeding
│   ├── migrate.sh         # Schema migrations
│   ├── connection-strings.sh  # Connection string generator
│   ├── health-check.sh    # Health verification
│   └── generate-password.sh   # Password generator
├── migrations/            # SQL migration files
│   ├── postgres/
│   ├── mariadb/
│   └── clickhouse/
├── examples/              # Override & replication examples
├── docs/                  # Extended documentation
├── .github/workflows/     # CI pipeline
├── Makefile               # Primary automation interface
├── .env.example           # Configuration template
└── README.md
```

## Documentation

| Document | Description |
|----------|-------------|
| [What is DIB?](docs/what-is-dib.md) | Comprehensive overview of the project |
| [Architecture](docs/architecture.md) | System design and data flow |
| [Database Guide](docs/databases.md) | Per-database details and comparison |
| [Replication](docs/replication.md) | PostgreSQL and MariaDB replication setup |
| [Shell Helpers](docs/helpers.md) | CLI shortcuts for all database engines |
| [Backup & Restore](docs/backup-restore.md) | Backup procedures and scheduling |
| [Migration Guide](docs/migration-guide.md) | Schema versioning with golang-migrate |
| [Adding a Database](docs/adding-a-database.md) | Guide for adding new database engines |
| [Security](SECURITY.md) | Security considerations and hardening |
| [Contributing](CONTRIBUTING.md) | How to contribute |
| [Roadmap](ROADMAP.md) | Future plans |

## Port Map

| Port | Service |
|------|---------|
| 3002 | Grafana |
| 3306 | MariaDB |
| 5050 | pgAdmin |
| 5432 | PostgreSQL |
| 5540 | RedisInsight |
| 6379 | Redis |
| 8080 | phpMyAdmin |
| 8081 | Mongo Express |
| 8123 | ClickHouse (HTTP + Play UI) |
| 8978 | CloudBeaver |
| 9000 | ClickHouse (native) |
| 9090 | Prometheus |
| 27017 | FerretDB (MongoDB wire) |

## Family

| Project | Description |
|---------|-------------|
| **DIB** | Database in a Box *(you are here)* |
| [SIB](https://github.com/matijazezelj/sib) | SIEM in a Box |
| [NIB](https://github.com/matijazezelj/nib) | NIDS in a Box |
| [AIB](https://github.com/matijazezelj/aib) | Assets in a Box |
| [OIB](https://github.com/matijazezelj/oib) | Observability in a Box |
| [SIB-K8s](https://github.com/matijazezelj/sib-k8s) | SIB on Kubernetes |

## License

[Apache License 2.0](LICENSE)

---

<p align="center">
  <sub>Built with 🐳 by <a href="https://github.com/matijazezelj">Matija Zezelj</a></sub>
</p>
