# Database Replication

DIB includes ready-to-use replication examples for PostgreSQL and MariaDB. Replication provides high availability, read scaling, and disaster recovery capabilities.

## PostgreSQL Streaming Replication

PostgreSQL uses streaming replication with a primary-replica setup. The replica stays synchronized by replaying Write-Ahead Log (WAL) records from the primary.

### Setup

```bash
# Copy the replication compose file
cp examples/replication/postgres/compose.yaml postgres/compose.yaml

# Start PostgreSQL with replication
make install-postgres
```

### What Gets Deployed

| Container | Port | Role |
|-----------|------|------|
| `dib-postgres` | 5432 | Primary (read/write) |
| `dib-postgres-replica` | 5433 | Replica (read-only) |

### How It Works

1. **Primary initialization** ([primary-init.sh](../examples/replication/postgres/primary-init.sh)):
   - Creates `replicator` user with `REPLICATION` privilege
   - Configures WAL settings (`wal_level=replica`, `max_wal_senders=3`)
   - Adds replication entry to `pg_hba.conf`

2. **Replica bootstrap**:
   - Waits for primary to be healthy
   - Uses `pg_basebackup` to clone the primary
   - Automatically configures as standby via `-R` flag

### Verify Replication

```bash
# Check replication status on primary
docker exec dib-postgres psql -U postgres -c "SELECT client_addr, state, sent_lsn, replay_lsn FROM pg_stat_replication;"

# Confirm replica is in recovery mode
docker exec dib-postgres-replica psql -U postgres -c "SELECT pg_is_in_recovery();"
# Should return: t

# Test replication lag
docker exec dib-postgres psql -U postgres -c "
  SELECT 
    CASE 
      WHEN pg_last_wal_receive_lsn() = pg_last_wal_replay_lsn() THEN 0
      ELSE EXTRACT(EPOCH FROM now() - pg_last_xact_replay_timestamp())
    END AS replication_lag_seconds;
" -h localhost -p 5433 2>/dev/null || \
docker exec dib-postgres-replica psql -U postgres -c "
  SELECT pg_last_wal_receive_lsn(), pg_last_wal_replay_lsn();"
```

### Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `POSTGRES_PORT` | `5432` | Primary port |
| `POSTGRES_REPLICA_PORT` | `5433` | Replica port |
| `POSTGRES_USER` | `postgres` | Superuser (used by both) |
| `POSTGRES_PASSWORD` | `postgres` | Password (used by replicator too) |

### Connect to Replica

```bash
# Direct connection
psql -h localhost -p 5433 -U postgres -d app

# Connection string
postgresql://postgres:postgres@localhost:5433/app
```

---

## PostgreSQL High Availability (Patroni)

For production environments requiring automatic failover, DIB includes a Patroni-based HA setup with:

- **3 PostgreSQL nodes** managed by Patroni
- **3 etcd nodes** for distributed consensus and leader election
- **HAProxy** for connection routing and load balancing

### Architecture

```
                    ┌─────────────┐
                    │   HAProxy   │
                    │ :5000 (RW)  │
                    │ :5001 (RO)  │
                    └──────┬──────┘
         ┌─────────────────┼─────────────────┐
         ▼                 ▼                 ▼
  ┌─────────────┐   ┌─────────────┐   ┌─────────────┐
  │  Patroni 1  │   │  Patroni 2  │   │  Patroni 3  │
  │ + Postgres  │   │ + Postgres  │   │ + Postgres  │
  │   :5432     │   │   :5433     │   │   :5434     │
  └──────┬──────┘   └──────┬──────┘   └──────┬──────┘
         │                 │                 │
         └─────────────────┼─────────────────┘
                           ▼
              ┌────────────────────────┐
              │      etcd cluster      │
              │  etcd1, etcd2, etcd3   │
              └────────────────────────┘
```

### Setup

The easiest way is to use the Makefile:

```bash
make install-postgres-ha
```

Or manually with docker compose:

```bash
docker network create dib-network 2>/dev/null || true
cd examples/replication/postgres-ha
docker compose --env-file ../../../.env up -d
```

### Makefile Commands

| Command | Description |
|---------|-------------|
| `make install-postgres-ha` | Install the HA cluster |
| `make start-postgres-ha` | Start the cluster |
| `make stop-postgres-ha` | Stop the cluster |
| `make uninstall-postgres-ha` | Remove cluster and volumes |
| `make status-postgres-ha` | Show cluster status (patronictl list) |
| `make logs-postgres-ha` | Tail Patroni logs |
| `make logs-haproxy` | Tail HAProxy logs |
| `make shell-postgres-ha` | psql shell via HAProxy |
| `make switchover-postgres-ha` | Planned switchover to another node |
| `make failover-postgres-ha` | Simulate failover (stops leader) |
| `make open-haproxy` | Open HAProxy stats UI |

### What Gets Deployed

| Container | Port | Role |
|-----------|------|------|
| `dib-etcd1/2/3` | — | Distributed consensus store |
| `dib-patroni1` | 5432, 8008 | PostgreSQL node + Patroni API |
| `dib-patroni2` | 5433, 8009 | PostgreSQL node + Patroni API |
| `dib-patroni3` | 5434, 8010 | PostgreSQL node + Patroni API |
| `dib-haproxy` | 5000, 5001, 7000 | Load balancer + stats UI |

### Endpoints

| Port | Purpose |
|------|---------|
| `5000` | **Primary** (read/write) — always routes to current leader |
| `5001` | **Replicas** (read-only) — load balanced across replicas |
| `7000` | HAProxy stats UI |
| `8008-8010` | Patroni REST API (per node) |

### Verify Cluster Status

```bash
# View cluster members and roles
docker exec dib-patroni1 patronictl list

# Expected output:
# + Cluster: dib-postgres-ha ----+---------+---------+----+-----------+
# | Member   | Host         | Role    | State   | TL | Lag in MB |
# +----------+--------------+---------+---------+----+-----------+
# | patroni1 | dib-patroni1 | Leader  | running |  1 |           |
# | patroni2 | dib-patroni2 | Replica | running |  1 |         0 |
# | patroni3 | dib-patroni3 | Replica | running |  1 |         0 |
# +----------+--------------+---------+---------+----+-----------+

# Check etcd cluster health
docker exec dib-etcd1 etcdctl endpoint health --cluster

# View HAProxy stats
open http://localhost:7000
```

### Connect to the Cluster

```bash
# Primary (read/write) - via HAProxy
psql -h localhost -p 5000 -U postgres -d postgres

# Replicas (read-only, load balanced) - via HAProxy
psql -h localhost -p 5001 -U postgres -d postgres

# Connection strings
postgresql://postgres:postgres@localhost:5000/postgres  # Primary
postgresql://postgres:postgres@localhost:5001/postgres  # Replicas
```

### Test Automatic Failover

```bash
# Check current leader
docker exec dib-patroni1 patronictl list

# Kill the current leader (assuming patroni1 is leader)
docker stop dib-patroni1

# Watch failover happen (new leader elected in ~10-30 seconds)
docker exec dib-patroni2 patronictl list

# Connections via HAProxy (:5000) automatically switch to new leader
psql -h localhost -p 5000 -U postgres -c "SELECT pg_is_in_recovery();"
# Should return: f (false = this is the primary)

# Restart the stopped node - it rejoins as replica
docker start dib-patroni1
sleep 10
docker exec dib-patroni2 patronictl list
```

### Manual Switchover

```bash
# Planned switchover to a specific node
docker exec dib-patroni1 patronictl switchover --master patroni1 --candidate patroni2 --force

# Or let Patroni choose the best candidate
docker exec dib-patroni1 patronictl switchover --force
```

### Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `POSTGRES_USER` | `postgres` | Superuser name |
| `POSTGRES_PASSWORD` | `postgres` | Superuser and replication password |

### psql Helper Commands

The cluster includes [psql helper commands](helpers.md#postgresql-psqlrc) with useful shortcuts. These are automatically loaded when you use `make shell-postgres-ha`.

**Quick reference:**

| Command | Description |
|---------|-------------|
| `:help` | Show all available commands |
| `:databases` | List databases with sizes |
| `:replication` | Show replication status |
| `:connections` | Show active connections |

See [Database Shell Helpers](helpers.md) for the full command list and helpers for other databases.

### Cleanup

```bash
# Stop all containers
cd examples/replication/postgres-ha
docker compose down

# Remove volumes (WARNING: deletes all data)
docker volume rm dib-etcd1-data dib-etcd2-data dib-etcd3-data \
  dib-patroni1-data dib-patroni2-data dib-patroni3-data
```

### Comparison: Streaming vs Patroni HA

| Aspect | Streaming Replication | Patroni HA |
|--------|----------------------|------------|
| Failover | Manual | Automatic (~10-30s) |
| Nodes | 2 (primary + replica) | 3+ (quorum-based) |
| Leader election | None | etcd-based |
| Connection endpoint | Direct to primary | HAProxy VIP |
| Split-brain protection | None | Yes (etcd quorum) |
| Complexity | Low | Medium |
| Use case | Dev/test, simple HA | Production |

---

## MariaDB Replication

MariaDB uses binary log (binlog) replication with a primary-replica topology.

### Setup

```bash
# Copy replication files
cp examples/replication/mariadb/compose.yaml mariadb/compose.yaml
cp examples/replication/mariadb/primary.cnf mariadb/
cp examples/replication/mariadb/replica.cnf mariadb/
cp examples/replication/mariadb/primary-init.sql mariadb/

# Start MariaDB with replication
make install-mariadb
```

### What Gets Deployed

| Container | Port | Role |
|-----------|------|------|
| `dib-mariadb` | 3306 | Primary (read/write) |
| `dib-mariadb-replica` | 3307 | Replica (read-only) |

### How It Works

1. **Primary configuration** ([primary.cnf](../examples/replication/mariadb/primary.cnf)):
   - Unique `server-id = 1`
   - Binary logging enabled (`log-bin = mysql-bin`)
   - Row-based replication format

2. **Primary initialization** ([primary-init.sql](../examples/replication/mariadb/primary-init.sql)):
   - Creates `replicator` user with `REPLICATION SLAVE` privilege

3. **Replica configuration** ([replica.cnf](../examples/replication/mariadb/replica.cnf)):
   - Unique `server-id = 2`
   - Relay log enabled
   - Read-only mode

### Configure Replica to Follow Primary

After both containers start, connect the replica to the primary:

```bash
# Get the primary's binary log position
docker exec dib-mariadb mariadb -u root -proot -e "SHOW MASTER STATUS\G"

# Note the File and Position values, then configure the replica
docker exec dib-mariadb-replica mariadb -u root -proot -e "
  CHANGE MASTER TO
    MASTER_HOST='dib-mariadb',
    MASTER_USER='replicator',
    MASTER_PASSWORD='replicator',
    MASTER_LOG_FILE='mysql-bin.000003',  -- Use actual File value
    MASTER_LOG_POS=XXX;                   -- Use actual Position value
  START SLAVE;
"
```

Or use GTID-based replication (simpler):

```bash
docker exec dib-mariadb-replica mariadb -u root -proot -e "
  SET GLOBAL gtid_slave_pos = '';
  CHANGE MASTER TO
    MASTER_HOST='dib-mariadb',
    MASTER_USER='replicator',
    MASTER_PASSWORD='replicator',
    MASTER_USE_GTID=slave_pos;
  START SLAVE;
"
```

### Verify Replication

```bash
# Check replica status
docker exec dib-mariadb-replica mariadb -u root -proot -e "SHOW SLAVE STATUS\G" | grep -E "(Slave_IO_Running|Slave_SQL_Running|Seconds_Behind_Master)"

# Expected output:
#   Slave_IO_Running: Yes
#   Slave_SQL_Running: Yes
#   Seconds_Behind_Master: 0

# Test with data
docker exec dib-mariadb mariadb -u root -proot -e "CREATE DATABASE IF NOT EXISTS test_replication;"
docker exec dib-mariadb-replica mariadb -u root -proot -e "SHOW DATABASES;" | grep test_replication
```

### Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `MYSQL_PORT` | `3306` | Primary port |
| `MYSQL_REPLICA_PORT` | `3307` | Replica port |
| `MYSQL_ROOT_PASSWORD` | `root` | Root password (both nodes) |

### Connect to Replica

```bash
# Direct connection
mariadb -h 127.0.0.1 -P 3307 -u root -proot

# Connection string
mysql://root:root@localhost:3307/app
```

---

## Best Practices

### Monitoring Replication

Both exporters include replication metrics:

- **PostgreSQL**: `pg_stat_replication` metrics in postgres-exporter
- **MariaDB**: `mysql_slave_status` metrics in mysqld-exporter

Check the Grafana dashboards for replication lag visualization.

### Production Considerations

1. **Network latency**: Place replicas in the same network region for low lag
2. **Backups**: Take backups from replicas to reduce primary load
3. **Failover**: Consider tools like Patroni (PostgreSQL) or MaxScale (MariaDB) for automatic failover
4. **Multiple replicas**: Extend the compose files to add more replicas

### Reverting to Standalone

To switch back to single-node mode:

```bash
# Stop the database
make stop-postgres  # or stop-mariadb

# Remove volumes
docker volume rm dib-postgres-data dib-postgres-replica-data
# or
docker volume rm dib-mariadb-data dib-mariadb-replica-data

# Restore original compose file
git checkout postgres/compose.yaml  # or mariadb/compose.yaml

# Reinstall
make install-postgres  # or install-mariadb
```

---

## Troubleshooting

### PostgreSQL: Replica Not Connecting

```bash
# Check replica logs
docker logs dib-postgres-replica

# Verify primary allows replication
docker exec dib-postgres cat /var/lib/postgresql/data/pg_hba.conf | grep replication

# Test replication user
docker exec dib-postgres-replica psql -h dib-postgres -U replicator -c "IDENTIFY_SYSTEM" replication=1
```

### MariaDB: Slave Not Running

```bash
# Check detailed status
docker exec dib-mariadb-replica mariadb -u root -proot -e "SHOW SLAVE STATUS\G"

# Look for Last_Error or Last_IO_Error fields
# Common issues:
# - Wrong MASTER_LOG_FILE/POS: Re-run CHANGE MASTER with correct values
# - Authentication failed: Verify replicator user exists on primary
# - Network: Ensure both containers are on dib-network
```

### Reset Replication

```bash
# PostgreSQL: Remove replica data and restart
docker stop dib-postgres-replica
docker volume rm dib-postgres-replica-data
docker start dib-postgres-replica

# MariaDB: Stop slave, reset, reconfigure
docker exec dib-mariadb-replica mariadb -u root -proot -e "STOP SLAVE; RESET SLAVE ALL;"
# Then re-run CHANGE MASTER TO...
```
