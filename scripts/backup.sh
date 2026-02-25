#!/usr/bin/env bash
set -euo pipefail

# ============================================
# DIB Backup Script
# Backs up all or individual databases
# ============================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# Load environment
if [[ -f "$PROJECT_DIR/.env" ]]; then
  set -a; source "$PROJECT_DIR/.env"; set +a
fi

BACKUP_DIR="${BACKUP_DIR:-$PROJECT_DIR/backups}"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
TARGET_DB="${1:-all}"

GREEN='\033[32m'
YELLOW='\033[33m'
RED='\033[31m'
CYAN='\033[36m'
RESET='\033[0m'

mkdir -p "$BACKUP_DIR"

backup_postgres() {
  echo -e "${CYAN}Backing up PostgreSQL...${RESET}"
  local outfile="$BACKUP_DIR/postgres_${TIMESTAMP}.sql.gz"
  docker exec dib-postgres pg_dumpall \
    -U "${POSTGRES_USER:-postgres}" \
    | gzip > "$outfile"
  echo -e "${GREEN}✓${RESET} PostgreSQL → $outfile ($(du -h "$outfile" | cut -f1))"
}

backup_mariadb() {
  echo -e "${CYAN}Backing up MariaDB...${RESET}"
  local outfile="$BACKUP_DIR/mariadb_${TIMESTAMP}.sql.gz"
  docker exec dib-mariadb mariadb-dump \
    -u root \
    -p"${MYSQL_ROOT_PASSWORD:-root}" \
    --all-databases \
    | gzip > "$outfile"
  echo -e "${GREEN}✓${RESET} MariaDB → $outfile ($(du -h "$outfile" | cut -f1))"
}

backup_redis() {
  echo -e "${CYAN}Backing up Redis...${RESET}"
  local outfile="$BACKUP_DIR/redis_${TIMESTAMP}.rdb"
  docker exec dib-redis redis-cli \
    -a "${REDIS_PASSWORD:-redis}" \
    --no-auth-warning \
    BGSAVE >/dev/null 2>&1
  sleep 2
  docker cp dib-redis:/data/dump.rdb "$outfile"
  echo -e "${GREEN}✓${RESET} Redis → $outfile ($(du -h "$outfile" | cut -f1))"
}

backup_clickhouse() {
  echo -e "${CYAN}Backing up ClickHouse...${RESET}"
  local outdir="$BACKUP_DIR/clickhouse_${TIMESTAMP}"
  mkdir -p "$outdir"
  docker exec dib-clickhouse clickhouse-client \
    --user "${CLICKHOUSE_USER:-default}" \
    --password "${CLICKHOUSE_PASSWORD:-clickhouse}" \
    --query "SHOW DATABASES" | while read -r db; do
    if [[ "$db" != "system" && "$db" != "information_schema" && "$db" != "INFORMATION_SCHEMA" ]]; then
      docker exec dib-clickhouse clickhouse-client \
        --user "${CLICKHOUSE_USER:-default}" \
        --password "${CLICKHOUSE_PASSWORD:-clickhouse}" \
        --query "SHOW CREATE DATABASE $db" > "$outdir/${db}_schema.sql" 2>/dev/null || true
      docker exec dib-clickhouse clickhouse-client \
        --user "${CLICKHOUSE_USER:-default}" \
        --password "${CLICKHOUSE_PASSWORD:-clickhouse}" \
        --query "SHOW TABLES FROM $db" 2>/dev/null | while read -r table; do
        docker exec dib-clickhouse clickhouse-client \
          --user "${CLICKHOUSE_USER:-default}" \
          --password "${CLICKHOUSE_PASSWORD:-clickhouse}" \
          --query "SHOW CREATE TABLE $db.$table" > "$outdir/${db}_${table}_schema.sql" 2>/dev/null || true
        docker exec dib-clickhouse clickhouse-client \
          --user "${CLICKHOUSE_USER:-default}" \
          --password "${CLICKHOUSE_PASSWORD:-clickhouse}" \
          --query "SELECT * FROM $db.$table FORMAT TabSeparated" > "$outdir/${db}_${table}_data.tsv" 2>/dev/null || true
      done
    fi
  done
  echo -e "${GREEN}✓${RESET} ClickHouse → $outdir/"
}

show_help() {
  echo "Usage: $0 [DATABASE]"
  echo ""
  echo "Backup databases to $BACKUP_DIR"
  echo ""
  echo "Arguments:"
  echo "  all          Backup all databases (default)"
  echo "  postgres     Backup PostgreSQL only"
  echo "  mariadb      Backup MariaDB only"
  echo "  redis        Backup Redis only"
  echo "  clickhouse   Backup ClickHouse only"
  echo ""
  echo "Examples:"
  echo "  $0              # Backup everything"
  echo "  $0 postgres     # Backup PostgreSQL only"
}

case "$TARGET_DB" in
  -h|--help)
    show_help
    ;;
  all)
    echo -e "${CYAN}Starting full backup...${RESET}"
    echo ""
    backup_postgres || echo -e "${YELLOW}! PostgreSQL backup failed (is it running?)${RESET}"
    backup_mariadb || echo -e "${YELLOW}! MariaDB backup failed (is it running?)${RESET}"
    backup_redis || echo -e "${YELLOW}! Redis backup failed (is it running?)${RESET}"
    backup_clickhouse || echo -e "${YELLOW}! ClickHouse backup failed (is it running?)${RESET}"
    echo ""
    echo -e "${GREEN}Backup complete.${RESET} Files in: $BACKUP_DIR"
    ;;
  postgres)
    backup_postgres
    ;;
  mariadb)
    backup_mariadb
    ;;
  redis)
    backup_redis
    ;;
  clickhouse)
    backup_clickhouse
    ;;
  *)
    echo -e "${RED}Unknown database: $TARGET_DB${RESET}"
    show_help
    exit 1
    ;;
esac
