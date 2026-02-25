#!/usr/bin/env bash
set -euo pipefail

# ============================================
# DIB Migration Script
# Wrapper around golang-migrate for schema migrations
# ============================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# Load environment
if [[ -f "$PROJECT_DIR/.env" ]]; then
  set -a; source "$PROJECT_DIR/.env"; set +a
fi

GREEN='\033[32m'
YELLOW='\033[33m'
RED='\033[31m'
CYAN='\033[36m'
RESET='\033[0m'

MIGRATE_IMAGE="migrate/migrate:v4"
ACTION="${1:-}"
TARGET_DB="${2:-}"

show_help() {
  echo "Usage: $0 <ACTION> <DATABASE>"
  echo ""
  echo "Run schema migrations using golang-migrate"
  echo ""
  echo "Actions:"
  echo "  up           Apply all pending migrations"
  echo "  down         Rollback last migration"
  echo "  version      Show current migration version"
  echo "  create NAME  Create new migration files"
  echo ""
  echo "Databases:"
  echo "  postgres     PostgreSQL migrations (migrations/postgres/)"
  echo "  mariadb      MariaDB migrations (migrations/mariadb/)"
  echo "  clickhouse   ClickHouse migrations (migrations/clickhouse/)"
  echo ""
  echo "Examples:"
  echo "  $0 up postgres          # Apply PostgreSQL migrations"
  echo "  $0 down mariadb         # Rollback last MariaDB migration"
  echo "  $0 create postgres add_users_table"
  echo "  $0 version postgres     # Check current version"
}

get_db_url() {
  case "$1" in
    postgres)
      echo "postgres://${POSTGRES_USER:-postgres}:${POSTGRES_PASSWORD:-postgres}@dib-postgres:5432/${POSTGRES_DB:-app}?sslmode=disable"
      ;;
    mariadb)
      echo "mysql://${MYSQL_USER:-app}:${MYSQL_PASSWORD:-app}@tcp(dib-mariadb:3306)/${MYSQL_DATABASE:-app}"
      ;;
    clickhouse)
      echo "clickhouse://dib-clickhouse:${CLICKHOUSE_NATIVE_PORT:-9000}?username=${CLICKHOUSE_USER:-default}&password=${CLICKHOUSE_PASSWORD:-clickhouse}&database=${CLICKHOUSE_DB:-app}"
      ;;
    *)
      echo -e "${RED}Unknown database: $1${RESET}" >&2
      exit 1
      ;;
  esac
}

if [[ -z "$ACTION" ]]; then
  show_help
  exit 1
fi

case "$ACTION" in
  -h|--help)
    show_help
    exit 0
    ;;
  create)
    if [[ -z "$TARGET_DB" || -z "${3:-}" ]]; then
      echo -e "${RED}Usage: $0 create <DATABASE> <MIGRATION_NAME>${RESET}"
      exit 1
    fi
    MIGRATION_NAME="$3"
    MIGRATION_DIR="$PROJECT_DIR/migrations/$TARGET_DB"
    mkdir -p "$MIGRATION_DIR"

    docker run --rm \
      -v "$MIGRATION_DIR:/migrations" \
      "$MIGRATE_IMAGE" \
      create -ext sql -dir /migrations -seq "$MIGRATION_NAME"

    echo -e "${GREEN}✓${RESET} Created migration files in migrations/$TARGET_DB/"
    ls -la "$MIGRATION_DIR/"*"$MIGRATION_NAME"* 2>/dev/null || true
    ;;
  up|down|version)
    if [[ -z "$TARGET_DB" ]]; then
      echo -e "${RED}Usage: $0 $ACTION <DATABASE>${RESET}"
      exit 1
    fi
    DB_URL=$(get_db_url "$TARGET_DB")
    MIGRATION_DIR="$PROJECT_DIR/migrations/$TARGET_DB"

    if [[ ! -d "$MIGRATION_DIR" ]]; then
      echo -e "${YELLOW}No migrations directory found: migrations/$TARGET_DB/${RESET}"
      exit 0
    fi

    echo -e "${CYAN}Running migrate $ACTION for $TARGET_DB...${RESET}"

    EXTRA_ARGS=""
    if [[ "$ACTION" == "down" ]]; then
      EXTRA_ARGS="1"
    fi

    docker run --rm \
      --network dib-network \
      -v "$MIGRATION_DIR:/migrations" \
      "$MIGRATE_IMAGE" \
      -path /migrations \
      -database "$DB_URL" \
      "$ACTION" $EXTRA_ARGS

    echo -e "${GREEN}✓${RESET} Migration $ACTION completed for $TARGET_DB"
    ;;
  *)
    echo -e "${RED}Unknown action: $ACTION${RESET}"
    show_help
    exit 1
    ;;
esac
