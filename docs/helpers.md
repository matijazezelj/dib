# Database Shell Helpers

DIB includes shell helper configurations for each database engine. These provide shortcuts, useful queries, and better formatting when working in database CLIs.

## PostgreSQL (.psqlrc)

The PostgreSQL helper provides shortcuts for common administrative queries.

**Location:** [scripts/helpers/psqlrc](../scripts/helpers/psqlrc)

### Installation

The helper is automatically loaded in the Patroni HA cluster. For standalone PostgreSQL or local use:

```bash
# Copy to home directory
cp scripts/helpers/psqlrc ~/.psqlrc

# Or mount in container (add to postgres/compose.yaml)
volumes:
  - ./scripts/helpers/psqlrc:/root/.psqlrc:ro
```

### Commands

Type the command name with a colon prefix in psql:

| Command | Description |
|---------|-------------|
| `:help` | Show all available commands |
| `:databases` | List databases with sizes |
| `:users` | List users/roles with permissions |
| `:schemas` | List schemas |
| `:tables` | List tables with sizes (top 20) |
| `:rowcounts` | Show estimated row counts |
| `:replication` | Show replication status (primary) |
| `:is_replica` | Check if this is a replica |
| `:lag` | Show replication lag (replica) |
| `:slots` | Show replication slots |
| `:connections` | Show active connections |
| `:conncount` | Connections by database |
| `:connlimits` | Connection limits vs current |
| `:kill_idle` | Kill idle connections >10 min |
| `:blocking` | Show blocking queries |
| `:locks` | Show blocked queries |
| `:lock_types` | Lock type summary |
| `:slow_queries` | Show slow queries (requires pg_stat_statements) |
| `:table_stats` | Table seq vs index scans |
| `:index_usage` | Index usage statistics |
| `:unused_indexes` | Indexes with 0 scans |
| `:cache_hit` | Cache hit ratios |
| `:db_sizes` | Database sizes |
| `:tablespaces` | Tablespace sizes |
| `:wal` | WAL status |
| `:version` | PostgreSQL version and uptime |
| `:settings` | Key configuration settings |

### Example

```
postgres@postgres=# :replication
 client_addr |  usename   | application_name |   state   | sent_lsn  | replay_lsn |   lag
-------------+------------+------------------+-----------+-----------+------------+---------
 172.20.0.6  | replicator | patroni2         | streaming | 0/3000148 | 0/3000148  | 0 bytes
 172.20.0.7  | replicator | patroni3         | streaming | 0/3000148 | 0/3000148  | 0 bytes

postgres@postgres=# :databases
  database  |  size   | max_conn
------------+---------+----------
 postgres   | 7753 kB |       -1
 app        | 7601 kB |       -1
```

---

## MariaDB (.my.cnf + SQL helpers)

MariaDB helpers include a config file for better CLI defaults and a SQL file with useful stored procedures.

**Location:** [scripts/helpers/my.cnf](../scripts/helpers/my.cnf), [scripts/helpers/mariadb-helpers.sql](../scripts/helpers/mariadb-helpers.sql)

### Installation

```bash
# Copy config to home directory
cp scripts/helpers/my.cnf ~/.my.cnf

# Or mount in container (add to mariadb/compose.yaml)
volumes:
  - ./scripts/helpers/my.cnf:/root/.my.cnf:ro
  - ./scripts/helpers/mariadb-helpers.sql:/docker-entrypoint-initdb.d/99-helpers.sql:ro
```

### Config Features (.my.cnf)

- Auto-reconnect on connection loss
- Pager with `less` for large outputs
- Safe updates (prevents UPDATE/DELETE without WHERE)
- Named prompt showing user@host

### Stored Procedures

After loading the SQL helpers, call them like functions:

| Procedure | Description |
|-----------|-------------|
| `CALL dib_databases()` | List databases with sizes |
| `CALL dib_tables()` | List tables with sizes |
| `CALL dib_users()` | List users and hosts |
| `CALL dib_processes()` | Show active processes |
| `CALL dib_kill_idle(300)` | Kill connections idle >N seconds |
| `CALL dib_replication()` | Show replica status |
| `CALL dib_variables('innodb%')` | Search variables by pattern |
| `CALL dib_table_stats()` | Table statistics |
| `CALL dib_index_stats()` | Index usage statistics |
| `CALL dib_engine_status()` | InnoDB engine status summary |

### Example

```sql
MariaDB [app]> CALL dib_databases();
+--------------------+------------+
| database           | size_mb    |
+--------------------+------------+
| app                | 0.25       |
| mysql              | 1.02       |
| information_schema | 0.00       |
+--------------------+------------+

MariaDB [app]> CALL dib_replication();
+------------------+------------------+---------------------+
| Slave_IO_Running | Slave_SQL_Running| Seconds_Behind_Master|
+------------------+------------------+---------------------+
| Yes              | Yes              | 0                   |
+------------------+------------------+---------------------+
```

---

## Redis (redis-cli functions)

Redis helpers are provided as shell functions and aliases.

**Location:** [scripts/helpers/redis-aliases.sh](../scripts/helpers/redis-aliases.sh)

### Installation

```bash
# Source aliases in your shell
source scripts/helpers/redis-aliases.sh

# Or add to .bashrc/.zshrc
echo 'source /path/to/dib/scripts/helpers/redis-aliases.sh' >> ~/.zshrc
```

### Shell Aliases

| Alias | Description |
|-------|-------------|
| `redis-info` | Show server info summary |
| `redis-mem` | Memory usage breakdown |
| `redis-clients` | Connected clients info |
| `redis-keys` | Count keys by pattern |
| `redis-big` | Find biggest keys |
| `redis-slow` | Show slow log |
| `redis-stats` | Keyspace statistics |
| `redis-monitor` | Live command monitor (Ctrl+C to stop) |
| `redis-flush-ask` | Flush with confirmation |

### Example

```bash
$ redis-info
# Server
redis_version:7.2.4
uptime_in_days:3
connected_clients:5
used_memory_human:2.5M
total_keys:1250

$ redis-big
# Biggest keys (by memory)
1) "cache:products" - 524288 bytes (string)
2) "session:abc123" - 102400 bytes (hash)
3) "queue:jobs" - 51200 bytes (list)
```

---

## ClickHouse (clickhouse-client config)

ClickHouse helpers include a client config and useful SQL queries.

**Location:** [scripts/helpers/clickhouse-client.xml](../scripts/helpers/clickhouse-client.xml), [scripts/helpers/clickhouse-helpers.sql](../scripts/helpers/clickhouse-helpers.sql)

### Installation

```bash
# Copy config
mkdir -p ~/.clickhouse-client
cp scripts/helpers/clickhouse-client.xml ~/.clickhouse-client/config.xml

# Or mount in container (add to clickhouse/compose.yaml)
volumes:
  - ./scripts/helpers/clickhouse-client.xml:/etc/clickhouse-client/config.xml:ro
```

### Config Features

- Pretty formatting with colors
- Progress bar for long queries
- Multiline mode (paste multi-line SQL)
- Output format defaults (Pretty for interactive, TabSeparated for pipes)

### Useful Queries

Save these as bookmarks or copy-paste:

```sql
-- Database sizes
SELECT database, formatReadableSize(sum(bytes_on_disk)) AS size
FROM system.parts GROUP BY database ORDER BY sum(bytes_on_disk) DESC;

-- Table sizes
SELECT database, table, formatReadableSize(sum(bytes_on_disk)) AS size,
       sum(rows) AS rows, count() AS parts
FROM system.parts WHERE active
GROUP BY database, table ORDER BY sum(bytes_on_disk) DESC LIMIT 20;

-- Running queries
SELECT query_id, user, elapsed, read_rows, 
       formatReadableSize(memory_usage) AS memory, query
FROM system.processes WHERE is_cancelled = 0;

-- Query log (recent slow queries)
SELECT query_start_time, query_duration_ms, read_rows,
       formatReadableSize(memory_usage) AS memory,
       substring(query, 1, 100) AS query_preview
FROM system.query_log
WHERE type = 'QueryFinish' AND query_duration_ms > 1000
ORDER BY query_start_time DESC LIMIT 20;

-- Replication status
SELECT database, table, replica_name, is_leader, 
       total_replicas, active_replicas, queue_size, inserts_in_queue
FROM system.replicas;

-- Merges in progress
SELECT database, table, elapsed, progress, 
       formatReadableSize(bytes_read_uncompressed) AS read,
       formatReadableSize(bytes_written_uncompressed) AS written
FROM system.merges;

-- Disk usage
SELECT name, path, formatReadableSize(free_space) AS free,
       formatReadableSize(total_space) AS total
FROM system.disks;

-- Current settings
SELECT name, value, changed, description
FROM system.settings WHERE changed = 1;
```

---

## Loading Helpers in Containers

To make helpers available in DIB containers, add volume mounts to your compose files:

### PostgreSQL

```yaml
# postgres/compose.yaml
volumes:
  - ./scripts/helpers/psqlrc:/root/.psqlrc:ro
```

### MariaDB

```yaml
# mariadb/compose.yaml
volumes:
  - ./scripts/helpers/my.cnf:/root/.my.cnf:ro
  - ./scripts/helpers/mariadb-helpers.sql:/docker-entrypoint-initdb.d/99-helpers.sql:ro
```

### ClickHouse

```yaml
# clickhouse/compose.yaml
volumes:
  - ./scripts/helpers/clickhouse-client.xml:/etc/clickhouse-client/config.xml:ro
```

---

## Creating Custom Helpers

Each helper file can be extended with your own shortcuts:

**PostgreSQL:** Add `\set name 'SELECT ...;'` lines to psqlrc  
**MariaDB:** Add `DELIMITER // CREATE PROCEDURE ...` to the SQL file  
**Redis:** Add shell functions to redis-aliases.sh  
**ClickHouse:** Add queries to a bookmarks file or create views in a `dib` database
