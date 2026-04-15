# PostgreSQL High Availability with Patroni

Production-grade PostgreSQL HA cluster with automatic failover.

## Components

- **3× etcd** — Distributed consensus for leader election
- **3× Patroni + PostgreSQL** — Database nodes with HA controller
- **1× HAProxy** — Connection routing and load balancing

## Quick Start

```bash
# From the project root
make install-postgres-ha

# Or manually
docker network create dib-network 2>/dev/null || true
docker compose --env-file ../../../.env up -d
```

## Endpoints

| Port | Purpose |
|------|---------|
| `5000` | Primary (read/write) |
| `5001` | Replicas (read-only, load balanced) |
| `7000` | HAProxy stats UI |

## Makefile Commands

```bash
make install-postgres-ha     # Install the cluster
make status-postgres-ha      # Show cluster status
make shell-postgres-ha       # psql shell with helper commands
make switchover-postgres-ha  # Planned switchover
make failover-postgres-ha    # Simulate failover
make logs-postgres-ha        # Tail logs
make stop-postgres-ha        # Stop cluster
make uninstall-postgres-ha   # Remove cluster and data
```

## psql Helper Commands

The cluster includes psql shortcuts from [scripts/helpers/psqlrc](../../../scripts/helpers/psqlrc). Use `make shell-postgres-ha` then:

```
:help         # Show all commands
:replication  # Show replication status
:databases    # List databases with sizes
:users        # List users/roles
:connections  # Show active connections
:lag          # Show replication lag
```

See [docs/helpers.md](../../../docs/helpers.md) for full documentation.

```bash
# Method 1: Via Makefile
make failover-postgres-ha

# Method 2: Manual
docker stop dib-patroni1
make status-postgres-ha  # New leader elected
```

See [docs/replication.md](../../../docs/replication.md) for full documentation.
