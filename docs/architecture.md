# Architecture

DIB (Database in a Box) uses a modular Docker Compose architecture where each component runs independently while sharing a common network.

## Overview

```
┌─────────────────────────────────────────────────────────────────┐
│                        dib-network                              │
│                                                                 │
│  ┌─────────┐ ┌─────────┐ ┌─────────┐ ┌──────────┐ ┌─────────┐│
│  │PostgreSQL│ │ MariaDB │ │  Redis  │ │ClickHouse│ │ FerretDB││
│  │  :5432   │ │  :3306  │ │  :6379  │ │:8123/9000│ │  :27017 ││
│  └────┬─────┘ └────┬────┘ └────┬────┘ └────┬─────┘ └────┬────┘│
│       │            │           │            │            │      │
│  ┌────┴────┐ ┌─────┴───┐ ┌────┴─────┐      │     ┌─────┴───┐ │
│  │ pgAdmin │ │phpMyAdmin│ │RedisInsig│      │     │MongoExpr │ │
│  │  :5050  │ │  :8080   │ │  :5540   │      │     │  :8081   │ │
│  └─────────┘ └──────────┘ └──────────┘      │     └──────────┘ │
│                                              │                  │
│  ┌──────────────────┐         ┌──────────────┘                  │
│  │   CloudBeaver    │         │  ClickHouse Play (:8123/play)   │
│  │     :8978        │         │                                 │
│  └──────────────────┘         └─────────────────────────────────│
│                                                                 │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │                    Monitoring                             │   │
│  │  ┌────────────┐  ┌────────────────────────────────────┐  │   │
│  │  │  Grafana   │  │         Prometheus                 │  │   │
│  │  │   :3002    │◄─┤          :9090                     │  │   │
│  │  └────────────┘  └──┬────────┬────────┬────────┬──────┘  │   │
│  │                     │        │        │        │          │   │
│  │              ┌──────┴──┐┌───┴────┐┌──┴─────┐┌─┴──────┐  │   │
│  │              │pg-export││my-exprt││rd-exprt││ch-exprt│  │   │
│  │              │  :9187  ││ :9104  ││ :9121  ││ :9116  │  │   │
│  │              └─────────┘└────────┘└────────┘└────────┘  │   │
│  └──────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
```

## Design Principles

### 1. Modular Composition

Each component has its own `compose.yaml` in a dedicated directory. This allows:

- Starting individual databases independently
- Removing components you don't need
- Overriding configuration per-component

### 2. Shared Network

All containers join `dib-network`, an external Docker network created by `make network`. This enables:

- Inter-container DNS resolution (e.g., `dib-postgres` resolves to the PostgreSQL container)
- Isolation from other Docker workloads
- Consistent service discovery

### 3. Environment-Driven Configuration

All ports, credentials, and versions are configured via `.env` file. The compose files use variable substitution with sensible defaults.

### 4. Security Hardening

Containers run with:

- `read_only: true` — filesystem is read-only where possible
- `cap_drop: [ALL]` — all Linux capabilities dropped
- `security_opt: [no-new-privileges:true]` — prevents privilege escalation
- Health checks on all database containers
- `restart: unless-stopped` — auto-restart on failure

### 5. Container Naming

All containers use the `dib-` prefix for easy identification:

| Container | Name |
|-----------|------|
| PostgreSQL | `dib-postgres` |
| MariaDB | `dib-mariadb` |
| Redis | `dib-redis` |
| ClickHouse | `dib-clickhouse` |
| FerretDB | `dib-ferretdb` |
| CloudBeaver | `dib-cloudbeaver` |
| pgAdmin | `dib-pgadmin` |
| phpMyAdmin | `dib-phpmyadmin` |
| RedisInsight | `dib-redisinsight` |
| Mongo Express | `dib-mongo-express` |
| Prometheus | `dib-prometheus` |
| Grafana | `dib-grafana` |

## Data Flow

### FerretDB Architecture

FerretDB provides MongoDB wire protocol compatibility backed by PostgreSQL:

```
Application  ──(MongoDB protocol)──►  FerretDB  ──(PostgreSQL protocol)──►  PostgreSQL
  :27017                                                                     (ferretdb db)
```

FerretDB uses a separate `ferretdb` database on the shared PostgreSQL instance, created automatically by the init script.

### Monitoring Pipeline

```
Databases  ──►  Exporters  ──►  Prometheus  ──►  Grafana
                (metrics)      (scrape/store)   (visualize)
```

Each exporter translates database-specific metrics into Prometheus format. Prometheus scrapes all exporters every 15 seconds. Grafana reads from Prometheus and displays pre-built dashboards.

## Directory Structure

```
dib/
├── postgres/          # PostgreSQL database
├── mariadb/           # MariaDB database
├── redis/             # Redis database
├── clickhouse/        # ClickHouse database
├── ferretdb/          # FerretDB (MongoDB-compatible)
├── cloudbeaver/       # Universal DB WebUI
├── pgadmin/           # PostgreSQL WebUI
├── phpmyadmin/        # MariaDB WebUI
├── redisinsight/      # Redis WebUI
├── mongo-express/     # MongoDB/FerretDB WebUI
├── prometheus/        # Metrics collection
├── exporters/         # Database metric exporters
├── grafana/           # Monitoring dashboards
├── scripts/           # Automation scripts
├── migrations/        # Database migration files
├── examples/          # Example configurations
├── docs/              # Documentation
├── Makefile           # Primary automation interface
└── .env.example       # Configuration template
```
