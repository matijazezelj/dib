#!/bin/bash
# ==========================================================
# PostgreSQL Primary Replication Init
# ==========================================================
# Creates replication user and configures streaming replication
# on the primary node.
# ==========================================================

set -e

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
    CREATE ROLE replicator WITH REPLICATION LOGIN PASSWORD '${POSTGRES_PASSWORD}';
EOSQL

# Append replication settings to postgresql.conf
cat >> "$PGDATA/postgresql.conf" <<EOF

# Replication settings
wal_level = replica
max_wal_senders = 3
wal_keep_size = 256MB
hot_standby = on
EOF

# Allow replication connections
echo "host replication replicator all md5" >> "$PGDATA/pg_hba.conf"
