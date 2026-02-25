# Database Guide

DIB supports five databases out of the box. Each can be used independently or combined.

## PostgreSQL

**Image:** `postgres:17`  
**Port:** `5432`  
**Container:** `dib-postgres`

PostgreSQL is a powerful, open-source relational database with excellent standards compliance and extensibility.

### Quick Access

```bash
# CLI
make shell-postgres

# Connection string
postgresql://postgres:postgres@localhost:5432/app

# WebUIs
make open-pgadmin     # pgAdmin at :5050
make open             # CloudBeaver at :8978
```

### Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `POSTGRES_VERSION` | `17` | Image tag |
| `POSTGRES_PORT` | `5432` | Host port |
| `POSTGRES_USER` | `postgres` | Superuser name |
| `POSTGRES_PASSWORD` | `postgres` | Superuser password |
| `POSTGRES_DB` | `app` | Default database |

### Init Scripts

Place `.sql` or `.sh` files in `postgres/init/` to run on first startup.

The included `01-create-ferretdb-db.sql` creates the `ferretdb` database used by FerretDB.

---

## MariaDB

**Image:** `mariadb:11`  
**Port:** `3306`  
**Container:** `dib-mariadb`

MariaDB is a community-developed fork of MySQL with enhanced features and performance.

### Quick Access

```bash
# CLI
make shell-mariadb

# Connection string
mysql://app:app@localhost:3306/app

# WebUI
make open-phpmyadmin  # phpMyAdmin at :8080
```

### Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `MYSQL_VERSION` | `11` | Image tag |
| `MYSQL_PORT` | `3306` | Host port |
| `MYSQL_ROOT_PASSWORD` | `root` | Root password |
| `MYSQL_DATABASE` | `app` | Default database |
| `MYSQL_USER` | `app` | Application user |
| `MYSQL_PASSWORD` | `app` | Application password |

---

## Redis

**Image:** `redis:7-alpine`  
**Port:** `6379`  
**Container:** `dib-redis`

Redis is an in-memory data structure store used as a database, cache, message broker, and streaming engine.

### Quick Access

```bash
# CLI
make shell-redis

# Connection string
redis://:redis@localhost:6379

# WebUI
make open-redisinsight  # RedisInsight at :5540
```

### Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `REDIS_VERSION` | `7-alpine` | Image tag |
| `REDIS_PORT` | `6379` | Host port |
| `REDIS_PASSWORD` | `redis` | Authentication password |

### Features Enabled

- **AOF persistence** (`--appendonly yes`) — data survives restarts
- **Password authentication** — required for all connections

---

## ClickHouse

**Image:** `clickhouse/clickhouse-server:24`  
**Ports:** `8123` (HTTP), `9000` (native)  
**Container:** `dib-clickhouse`

ClickHouse is a column-oriented OLAP database for real-time analytics on large datasets.

### Quick Access

```bash
# CLI
make shell-clickhouse

# HTTP API
curl 'http://localhost:8123/?query=SELECT+1'

# Built-in Play UI
make open-clickhouse-play  # :8123/play
```

### Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `CLICKHOUSE_VERSION` | `24` | Image tag |
| `CLICKHOUSE_HTTP_PORT` | `8123` | HTTP port |
| `CLICKHOUSE_NATIVE_PORT` | `9000` | Native protocol port |
| `CLICKHOUSE_USER` | `default` | Default user |
| `CLICKHOUSE_PASSWORD` | `clickhouse` | Default password |
| `CLICKHOUSE_DB` | `app` | Default database |

---

## FerretDB

**Image:** `ghcr.io/ferretdb/ferretdb:1`  
**Port:** `27017`  
**Container:** `dib-ferretdb`

FerretDB is an open-source MongoDB alternative that translates MongoDB wire protocol queries into SQL, using PostgreSQL as the backend.

### Quick Access

```bash
# MongoDB CLI (requires mongosh)
mongosh "mongodb://postgres:postgres@localhost:27017/ferretdb?authMechanism=PLAIN"

# WebUI
make open-mongo-express  # Mongo Express at :8081
```

### Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `FERRETDB_VERSION` | `1` | Image tag |
| `FERRETDB_PORT` | `27017` | Host port (MongoDB wire protocol) |

### Architecture Note

FerretDB requires PostgreSQL. It uses a separate `ferretdb` database on the shared PostgreSQL instance. Starting FerretDB automatically starts PostgreSQL if not already running.

### Limitations

- Not all MongoDB features are supported ([compatibility matrix](https://docs.ferretdb.io/reference/supported-commands/))
- Performance characteristics differ from native MongoDB
- Aggregation pipeline support is partial

---

## Comparison Table

| Feature | PostgreSQL | MariaDB | Redis | ClickHouse | FerretDB |
|---------|-----------|---------|-------|------------|----------|
| Type | Relational | Relational | Key-Value | Columnar | Document |
| Protocol | PostgreSQL | MySQL | RESP | HTTP/Native | MongoDB |
| ACID | Full | Full | Partial | Partial | Full* |
| Best For | General OLTP | MySQL compat | Caching/queues | Analytics | MongoDB compat |
| WebUI | pgAdmin | phpMyAdmin | RedisInsight | Play UI | Mongo Express |

*FerretDB inherits PostgreSQL's ACID properties.
