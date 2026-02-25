# Backup & Restore Guide

DIB provides automated backup and restore scripts for all databases.

## Quick Start

```bash
# Backup all databases
make backup

# Backup a specific database
make backup-postgres
make backup-mariadb
make backup-redis
make backup-clickhouse

# Restore from backup
make restore DB=postgres FILE=backups/postgres_20250224_120000.sql.gz
```

## Backup Details

### PostgreSQL

- **Tool:** `pg_dumpall`
- **Format:** Gzipped SQL (`.sql.gz`)
- **Contents:** All databases, roles, and permissions
- **Output:** `backups/postgres_YYYYMMDD_HHMMSS.sql.gz`

```bash
# Manual backup
docker exec dib-postgres pg_dumpall -U postgres | gzip > backup.sql.gz

# Single database backup
docker exec dib-postgres pg_dump -U postgres app | gzip > app.sql.gz
```

### MariaDB

- **Tool:** `mariadb-dump`
- **Format:** Gzipped SQL (`.sql.gz`)
- **Contents:** All databases (with `--all-databases`)
- **Output:** `backups/mariadb_YYYYMMDD_HHMMSS.sql.gz`

```bash
# Manual backup
docker exec dib-mariadb mariadb-dump -u root -proot --all-databases | gzip > backup.sql.gz
```

### Redis

- **Tool:** `BGSAVE` + file copy
- **Format:** RDB snapshot (`.rdb`)
- **Contents:** Full dataset snapshot
- **Output:** `backups/redis_YYYYMMDD_HHMMSS.rdb`

```bash
# Manual backup
docker exec dib-redis redis-cli -a redis --no-auth-warning BGSAVE
docker cp dib-redis:/data/dump.rdb ./backup.rdb
```

### ClickHouse

- **Tool:** `clickhouse-client` with `SELECT INTO OUTFILE`
- **Format:** Tab-separated per-table exports
- **Contents:** Each table exported individually
- **Output:** `backups/clickhouse_YYYYMMDD_HHMMSS/`

```bash
# Manual backup (single table)
docker exec dib-clickhouse clickhouse-client \
  --user default --password clickhouse \
  --query "SELECT * FROM app.my_table FORMAT TabSeparated" > table.tsv
```

## Restore Details

### PostgreSQL Restore

```bash
make restore DB=postgres FILE=backups/postgres_20250224_120000.sql.gz
```

The script will:
1. Decompress the gzipped SQL dump
2. Pipe it into `psql` on the running container
3. Report success or failure

### MariaDB Restore

```bash
make restore DB=mariadb FILE=backups/mariadb_20250224_120000.sql.gz
```

The script will:
1. Decompress the gzipped SQL dump
2. Pipe it into `mariadb` on the running container
3. Report success or failure

### Redis Restore

```bash
make restore DB=redis FILE=backups/redis_20250224_120000.rdb
```

The script will:
1. Stop the Redis container
2. Copy the RDB file into the data volume
3. Restart the container

> **Warning:** Redis restore replaces ALL data in the instance.

## Scheduled Backups

DIB doesn't include a built-in scheduler, but you can use cron:

```bash
# Backup all databases daily at 2 AM
0 2 * * * cd /path/to/dib && make backup >> /var/log/dib-backup.log 2>&1
```

## Backup Retention

The backup scripts don't automatically clean old backups. Manage retention manually:

```bash
# Keep only last 7 days of backups
find backups/ -type f -mtime +7 -delete
```

## Best Practices

1. **Test restores regularly** — a backup is only as good as its restore
2. **Store backups off-site** — copy to S3, GCS, or another machine
3. **Monitor backup size** — growing backups may indicate data issues
4. **Use consistent naming** — the scripts handle this automatically
5. **Stop writes during restore** — especially for Redis restore operations
