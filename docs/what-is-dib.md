# What is DIB?

**DIB (Database in a Box)** is a one-command, containerized database platform that gives developers and aspiring DBAs a complete, ready-to-use environment with multiple database engines, web-based management UIs, monitoring dashboards, and day-to-day automation — all running locally via Docker Compose.

Instead of spending hours installing, configuring, and wiring together databases, exporters, dashboards, and admin tools, you run `make install` and everything is up in minutes.

---

## The Problem DIB Solves

Setting up a database development environment typically involves:

1. Installing the database server (and the right version)
2. Configuring authentication, networking, and storage
3. Finding and connecting a management UI
4. Setting up monitoring so you know what's happening inside
5. Writing backup scripts, migration tooling, seed data loaders
6. Repeating all of the above for every database engine you need

This is tedious, error-prone, and hard to reproduce across machines and teams. DIB collapses all of it into a single project that works identically everywhere Docker runs.

---

## What DIB Provides

### Five Database Engines

DIB ships five production-grade databases covering the major paradigms:

| Database | Version | Type | Best For |
|----------|---------|------|----------|
| **PostgreSQL** | 17 | Relational (OLTP) | General-purpose applications, complex queries, extensions |
| **MariaDB** | 11 | Relational (OLTP) | MySQL-compatible workloads, web applications |
| **Redis** | 7 | In-memory key-value | Caching, sessions, queues, leaderboards, pub/sub |
| **ClickHouse** | 24 | Columnar (OLAP) | Real-time analytics on large datasets, time-series data |
| **FerretDB** | 1 | Document (MongoDB-compatible) | MongoDB wire protocol backed by PostgreSQL storage |

Each database runs in its own hardened container with health checks, persistent volumes, and configurable ports and credentials. They can be started individually (`make install-postgres`) or all at once (`make install`).

### Six Web-Based Management UIs

Every database gets a browser-based admin interface — no desktop clients required:

| UI | Serves | Port | What It Does |
|----|--------|------|-------------|
| **CloudBeaver** | All databases | 8978 | Universal SQL editor and database navigator. Connect to any of the five databases from a single interface. |
| **pgAdmin** | PostgreSQL | 5050 | Full-featured PostgreSQL administration: query tool, schema browser, server monitoring, backup/restore UI. Auto-configured with the DIB PostgreSQL connection. |
| **phpMyAdmin** | MariaDB | 8080 | Visual table browser, SQL editor, import/export, user management for MariaDB/MySQL. |
| **RedisInsight** | Redis | 5540 | Key browser, CLI, slow log viewer, memory analysis for Redis. |
| **Mongo Express** | FerretDB | 8081 | Document browser and editor for MongoDB-compatible databases. |
| **ClickHouse Play** | ClickHouse | 8123/play | Built-in SQL playground with syntax highlighting and result visualization. |

### Full Monitoring Stack

DIB includes a complete Prometheus + Grafana observability pipeline:

- **Four Prometheus exporters** translate each database's internal metrics into a standard format:
  - `postgres-exporter` (port 9187) — connections, transactions, cache hit ratio, locks, table sizes
  - `mysqld-exporter` (port 9104) — queries per second, InnoDB buffer pool, slow queries, replication lag
  - `redis-exporter` (port 9121) — memory usage, connected clients, hit/miss ratio, commands per second
  - `clickhouse-exporter` (port 9116) — active queries, inserted rows, merge rate, memory tracking

- **Prometheus** (port 9090) scrapes all exporters every 15 seconds and stores 30 days of metric history.

- **Grafana** (port 3002) ships with five pre-built dashboards:
  - PostgreSQL Overview
  - MariaDB Overview
  - Redis Overview
  - ClickHouse Overview
  - Database Fleet (combined view with links to individual dashboards)

  Grafana is also pre-configured with direct datasource connections to PostgreSQL, MariaDB, and ClickHouse, so you can write ad-hoc metric queries beyond what the dashboards show.

### Automation Scripts

DIB automates the repetitive tasks of database operations:

| Script | What It Does |
|--------|-------------|
| **backup.sh** | Dumps all databases (or a specific one) into timestamped files in `backups/`. Uses `pg_dumpall`, `mariadb-dump`, Redis `BGSAVE`, and ClickHouse table exports. |
| **restore.sh** | Restores a database from a backup file. Handles `.sql.gz` (PostgreSQL/MariaDB) and `.rdb` (Redis) formats. |
| **seed.sh** | Populates every database with realistic sample data — employees, products, orders, sessions, events, access logs — so you have something to query immediately. |
| **migrate.sh** | Schema versioning powered by [golang-migrate](https://github.com/golang-migrate/migrate). Supports `up`, `down`, `version`, and `create` actions for PostgreSQL, MariaDB, and ClickHouse. |
| **connection-strings.sh** | Prints connection URIs, CLI commands, Docker exec commands, and driver snippets for Python, Node.js, Go, and Java — for every database. |
| **health-check.sh** | Checks every database, WebUI, and monitoring component. Reports pass/fail/skip counts. |
| **generate-password.sh** | Generates cryptographically random passwords using OpenSSL. |

### Makefile-Driven Interface

The Makefile is the single entry point for everything. Run `make help` to see all 50+ targets:

```
make install              # Full stack deployment
make install-postgres     # Single database
make start / stop         # Lifecycle management
make status               # Service status + health
make health               # Quick health check
make doctor               # Full diagnostics (Docker, network, ports)
make info                 # Endpoints and credentials
make connection-strings   # Connection strings for all languages
make demo                 # Seed sample data
make backup               # Backup all databases
make restore DB=x FILE=y  # Restore from backup
make migrate ACTION=up DB=x  # Run migrations
make open                 # Open CloudBeaver
make open-grafana         # Open Grafana dashboards
make shell-postgres       # psql shell
make logs-postgres        # Tail logs
make uninstall            # Remove everything
```

Per-database variants exist for most targets (`install-`, `start-`, `stop-`, `logs-`, `shell-`, `backup-`, `open-`).

---

## Architecture in Detail

### Modular Compose Files

DIB does **not** use a single monolithic `docker-compose.yml`. Each component has its own `compose.yaml` in a dedicated subdirectory:

```
postgres/compose.yaml       # PostgreSQL
mariadb/compose.yaml        # MariaDB
redis/compose.yaml          # Redis
clickhouse/compose.yaml     # ClickHouse
ferretdb/compose.yaml       # FerretDB
cloudbeaver/compose.yaml    # CloudBeaver
pgadmin/compose.yaml        # pgAdmin
phpmyadmin/compose.yaml     # phpMyAdmin
redisinsight/compose.yaml   # RedisInsight
mongo-express/compose.yaml  # Mongo Express
prometheus/compose.yaml     # Prometheus
exporters/compose.yaml      # All 4 metric exporters
grafana/compose.yaml        # Grafana
```

This means you can:
- Start only the databases you need (e.g., just PostgreSQL and Redis)
- Remove components you don't care about
- Override individual components without affecting others
- Understand each service's configuration in isolation

### Shared Docker Network

All containers join a single external Docker network called `dib-network`. This provides:

- **DNS-based service discovery**: containers reference each other by name (e.g., `dib-postgres`, `dib-mariadb`)
- **Network isolation**: DIB containers are separated from other Docker workloads
- **Cross-compose communication**: services in different compose files can talk to each other

The network is created automatically by `make install` or `make network`.

### Centralized Configuration

A single `.env` file at the project root controls all ports, credentials, and image versions. Every compose file references it via `--env-file`. Variables use sensible defaults, so DIB works without any `.env` file at all — it auto-creates one from `.env.example` on first install.

### Container Security

Every container is hardened with defense-in-depth measures:

| Measure | Purpose |
|---------|---------|
| `read_only: true` | Filesystem is read-only; prevents tampering |
| `cap_drop: [ALL]` | Drops all Linux capabilities |
| `security_opt: [no-new-privileges:true]` | Blocks privilege escalation |
| `tmpfs` mounts | Writable directories only where required (e.g., `/tmp`, `/run`) |
| Health checks | Every database has a health check for orchestration and monitoring |
| `restart: unless-stopped` | Automatic recovery from crashes |

### FerretDB: MongoDB Without MongoDB

FerretDB is an open-source proxy that accepts MongoDB wire protocol connections and translates them into PostgreSQL SQL. In DIB, FerretDB shares the PostgreSQL instance (using a separate `ferretdb` database created automatically) rather than requiring a second PostgreSQL container. This means:

- MongoDB clients (e.g., `mongosh`, Mongoose, PyMongo) connect to port 27017
- Data is stored in PostgreSQL with full ACID guarantees
- No MongoDB license concerns

### Schema Migrations

DIB includes a migration framework using the [golang-migrate](https://github.com/golang-migrate/migrate) Docker image. Migration SQL files live in `migrations/{postgres,mariadb,clickhouse}/` with up/down pairs. The framework tracks which migrations have been applied and ensures they run in order.

---

## Who Is DIB For?

### Developers

- Spin up any database for local development in seconds
- Switch between database engines to evaluate which fits your project
- Get connection strings for your language without reading docs
- Seed realistic sample data for testing
- Use the WebUI instead of remembering CLI syntax

### Future DBAs & Students

- Learn multiple database engines side by side
- Practice backup and restore procedures
- Understand monitoring metrics and what they mean
- Experiment with migrations and schema evolution
- See how databases compare under the same workload

### Teams

- Standardize the database development environment across the team
- Onboard new developers with `git clone && make install`
- Test application code against multiple databases in CI
- Prototype multi-database architectures (OLTP + OLAP + cache)

### DevOps Engineers

- Evaluate database monitoring pipelines
- Prototype Grafana dashboards before deploying to production
- Test backup/restore automation
- Validate Docker Compose patterns and security hardening

---

## How DIB Fits in the \*-in-a-Box Family

DIB is part of a suite of containerized platforms that each focus on a different domain:

| Project | Full Name | Purpose |
|---------|-----------|---------|
| **DIB** | Database in a Box | Multi-database platform with UIs and monitoring |
| **SIB** | SIEM in a Box | Security information and event management |
| **NIB** | NIDS in a Box | Network intrusion detection system |
| **AIB** | Assets in a Box | Asset inventory and management |
| **OIB** | Observability in a Box | Application observability (logs, metrics, traces) |
| **SIB-K8s** | SIB on Kubernetes | Kubernetes deployment of SIB |

All projects share the same conventions:
- Per-component `compose.yaml` files
- Makefile as the primary interface
- `.env`-driven configuration
- Container naming with project prefix (`dib-`, `sib-`, `nib-`, etc.)
- Security-hardened containers
- Grafana monitoring on non-conflicting ports (SIB: 3000, NIB: 3001, DIB: 3002)

The projects can run side-by-side on the same machine since their port ranges and network names don't overlap.

---

## Quick Example: From Zero to Working

```bash
# 1. Clone and install (2-3 minutes)
git clone https://github.com/matijazezelj/dib.git
cd dib
make install

# 2. Load sample data
make demo

# 3. Open a database shell
make shell-postgres
# => psql prompt, ready to query

# 4. Or use the browser
make open           # CloudBeaver for all databases
make open-grafana   # Monitoring dashboards

# 5. Check everything is healthy
make status

# 6. Get connection strings for your app
make connection-strings
# => URIs, CLI commands, and code snippets for Python, Node, Go, Java

# 7. Backup before you break things
make backup

# 8. Done for the day
make stop
```

---

## Port Reference

| Port | Service | Protocol |
|------|---------|----------|
| 3002 | Grafana | HTTP |
| 3306 | MariaDB | MySQL wire |
| 5050 | pgAdmin | HTTP |
| 5432 | PostgreSQL | PostgreSQL wire |
| 5540 | RedisInsight | HTTP |
| 6379 | Redis | RESP |
| 8080 | phpMyAdmin | HTTP |
| 8081 | Mongo Express | HTTP |
| 8123 | ClickHouse HTTP + Play UI | HTTP |
| 8978 | CloudBeaver | HTTP |
| 9000 | ClickHouse native | ClickHouse native |
| 9090 | Prometheus | HTTP |
| 9104 | MariaDB exporter | HTTP (metrics) |
| 9116 | ClickHouse exporter | HTTP (metrics) |
| 9121 | Redis exporter | HTTP (metrics) |
| 9187 | PostgreSQL exporter | HTTP (metrics) |
| 27017 | FerretDB | MongoDB wire |

All ports are configurable via `.env`.

---

## Technology Stack

| Layer | Technologies |
|-------|-------------|
| **Runtime** | Docker, Docker Compose V2 |
| **Databases** | PostgreSQL 17, MariaDB 11, Redis 7, ClickHouse 24, FerretDB 1 |
| **Web UIs** | CloudBeaver, pgAdmin 4, phpMyAdmin, RedisInsight 2, Mongo Express 1 |
| **Monitoring** | Prometheus 2.54, Grafana 11.4 |
| **Exporters** | postgres-exporter 0.16, mysqld-exporter 0.16, redis-exporter 1.66, clickhouse-exporter |
| **Migrations** | golang-migrate v4 |
| **Automation** | GNU Make, Bash |
| **CI/CD** | GitHub Actions |
| **License** | Apache 2.0 |
