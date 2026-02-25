# Migration Guide

DIB includes a migration system powered by [golang-migrate](https://github.com/golang-migrate/migrate) for schema versioning on PostgreSQL, MariaDB, and ClickHouse.

## Quick Start

```bash
# Run all pending migrations
make migrate ACTION=up DB=postgres

# Rollback last migration
make migrate ACTION=down DB=postgres

# Check current version
make migrate ACTION=version DB=postgres

# Create a new migration
make migrate ACTION=create DB=postgres NAME=add_orders_table
```

## How It Works

Migrations are SQL files stored in `migrations/<database>/` with a numbered naming convention:

```
migrations/
├── postgres/
│   ├── 000001_init.up.sql     # Apply: creates initial schema
│   └── 000001_init.down.sql   # Rollback: drops initial schema
├── mariadb/
│   ├── 000001_init.up.sql
│   └── 000001_init.down.sql
└── clickhouse/
    ├── 000001_init.up.sql
    └── 000001_init.down.sql
```

### Naming Convention

```
{sequence}_{description}.{direction}.sql
```

- **sequence**: 6-digit zero-padded number (e.g., `000001`)
- **description**: Snake_case description (e.g., `add_orders_table`)
- **direction**: `up` (apply) or `down` (rollback)

## Usage

### Run Migrations Up

Apply all pending migrations:

```bash
make migrate ACTION=up DB=postgres
make migrate ACTION=up DB=mariadb
make migrate ACTION=up DB=clickhouse
```

### Rollback

Roll back the last migration:

```bash
make migrate ACTION=down DB=postgres
```

### Check Version

See the current migration version:

```bash
make migrate ACTION=version DB=postgres
```

### Create New Migration

Generate empty migration files:

```bash
make migrate ACTION=create DB=postgres NAME=add_products_table
```

This creates:
- `migrations/postgres/000002_add_products_table.up.sql`
- `migrations/postgres/000002_add_products_table.down.sql`

## Writing Migrations

### PostgreSQL Example

**Up:**
```sql
CREATE TABLE IF NOT EXISTS orders (
    id          SERIAL PRIMARY KEY,
    user_id     INTEGER NOT NULL REFERENCES users(id),
    total       DECIMAL(10, 2) NOT NULL,
    status      VARCHAR(50) DEFAULT 'pending',
    created_at  TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_orders_user_id ON orders(user_id);
CREATE INDEX idx_orders_status ON orders(status);
```

**Down:**
```sql
DROP TABLE IF EXISTS orders;
```

### MariaDB Example

**Up:**
```sql
CREATE TABLE IF NOT EXISTS orders (
    id          INT AUTO_INCREMENT PRIMARY KEY,
    user_id     INT NOT NULL,
    total       DECIMAL(10, 2) NOT NULL,
    status      VARCHAR(50) DEFAULT 'pending',
    created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id)
) ENGINE=InnoDB;

CREATE INDEX idx_orders_user_id ON orders(user_id);
```

**Down:**
```sql
DROP TABLE IF EXISTS orders;
```

### ClickHouse Example

**Up:**
```sql
CREATE TABLE IF NOT EXISTS app.orders (
    id          UInt64,
    user_id     UInt64,
    total       Decimal(10, 2),
    status      LowCardinality(String),
    created_at  DateTime DEFAULT now()
) ENGINE = MergeTree()
ORDER BY (created_at, id);
```

**Down:**
```sql
DROP TABLE IF EXISTS app.orders;
```

## Best Practices

1. **Always write both up and down** — every migration should be reversible
2. **One change per migration** — keep migrations focused and atomic
3. **Never modify applied migrations** — create a new migration instead
4. **Test rollbacks** — ensure `down` migrations actually work
5. **Use IF EXISTS / IF NOT EXISTS** — make migrations idempotent where possible
6. **Back up before migrating production** — `make backup` before `make migrate`

## Troubleshooting

### Dirty Migration State

If a migration fails midway, the state may be "dirty":

```bash
# Check current state
make migrate ACTION=version DB=postgres
# Output will show "dirty" if there's an issue

# Force set to a specific version (use with caution)
./scripts/migrate.sh force postgres <version_number>
```

### Connection Issues

If migrations fail to connect, verify:

1. Database is running: `make status`
2. Network exists: `docker network inspect dib-network`
3. Credentials match `.env` file

### Redis and FerretDB

These databases don't support traditional SQL migrations:

- **Redis:** Schema-less; use `scripts/seed.sh` for initial data
- **FerretDB:** Uses MongoDB collections; schema is implicit
