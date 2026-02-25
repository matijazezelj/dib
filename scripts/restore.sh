#!/usr/bin/env bash
set -euo pipefail

# ============================================
# DIB Restore Script
# Restores databases from backup files
# ============================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# Load environment
if [[ -f "$PROJECT_DIR/.env" ]]; then
  set -a; source "$PROJECT_DIR/.env"; set +a
fi

BACKUP_DIR="${BACKUP_DIR:-$PROJECT_DIR/backups}"
TARGET_DB="${1:-}"
BACKUP_FILE="${2:-}"

GREEN='\033[32m'
YELLOW='\033[33m'
RED='\033[31m'
CYAN='\033[36m'
RESET='\033[0m'

restore_postgres() {
  local file="$1"
  echo -e "${CYAN}Restoring PostgreSQL from $file...${RESET}"
  if [[ "$file" == *.gz ]]; then
    gunzip -c "$file" | docker exec -i dib-postgres psql -U "${POSTGRES_USER:-postgres}"
  else
    docker exec -i dib-postgres psql -U "${POSTGRES_USER:-postgres}" < "$file"
  fi
  echo -e "${GREEN}✓${RESET} PostgreSQL restored"
}

restore_mariadb() {
  local file="$1"
  echo -e "${CYAN}Restoring MariaDB from $file...${RESET}"
  if [[ "$file" == *.gz ]]; then
    gunzip -c "$file" | docker exec -i dib-mariadb mariadb -u root -p"${MYSQL_ROOT_PASSWORD:-root}"
  else
    docker exec -i dib-mariadb mariadb -u root -p"${MYSQL_ROOT_PASSWORD:-root}" < "$file"
  fi
  echo -e "${GREEN}✓${RESET} MariaDB restored"
}

restore_redis() {
  local file="$1"
  echo -e "${CYAN}Restoring Redis from $file...${RESET}"
  echo -e "${YELLOW}! Stopping Redis for RDB restore...${RESET}"
  docker stop dib-redis
  docker cp "$file" dib-redis:/data/dump.rdb
  docker start dib-redis
  echo -e "${GREEN}✓${RESET} Redis restored"
}

show_help() {
  echo "Usage: $0 <DATABASE> <BACKUP_FILE>"
  echo ""
  echo "Restore a database from a backup file"
  echo ""
  echo "Arguments:"
  echo "  DATABASE     postgres | mariadb | redis | clickhouse"
  echo "  BACKUP_FILE  Path to the backup file"
  echo ""
  echo "Examples:"
  echo "  $0 postgres backups/postgres_20260224_020000.sql.gz"
  echo "  $0 mariadb backups/mariadb_20260224_020000.sql.gz"
  echo "  $0 redis backups/redis_20260224_020000.rdb"
  echo ""
  echo "Available backups:"
  if [[ -d "$BACKUP_DIR" ]]; then
    ls -lh "$BACKUP_DIR"/ 2>/dev/null || echo "  No backups found"
  else
    echo "  Backup directory not found: $BACKUP_DIR"
  fi
}

if [[ -z "$TARGET_DB" || -z "$BACKUP_FILE" ]]; then
  if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
    show_help
    exit 0
  fi
  echo -e "${RED}Error: Both DATABASE and BACKUP_FILE are required${RESET}"
  echo ""
  show_help
  exit 1
fi

if [[ ! -f "$BACKUP_FILE" ]]; then
  echo -e "${RED}Error: Backup file not found: $BACKUP_FILE${RESET}"
  exit 1
fi

case "$TARGET_DB" in
  postgres)
    restore_postgres "$BACKUP_FILE"
    ;;
  mariadb)
    restore_mariadb "$BACKUP_FILE"
    ;;
  redis)
    restore_redis "$BACKUP_FILE"
    ;;
  clickhouse)
    echo -e "${YELLOW}ClickHouse restore: import TSV/SQL files from the backup directory manually.${RESET}"
    echo "  Example: cat schema.sql | docker exec -i dib-clickhouse clickhouse-client"
    ;;
  *)
    echo -e "${RED}Unknown database: $TARGET_DB${RESET}"
    show_help
    exit 1
    ;;
esac
