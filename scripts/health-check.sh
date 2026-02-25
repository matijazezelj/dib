#!/usr/bin/env bash
set -euo pipefail

# ============================================
# DIB Health Check Script
# Comprehensive health check for all databases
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
BOLD='\033[1m'
RESET='\033[0m'

PASSED=0
FAILED=0
SKIPPED=0

check() {
  local name="$1"
  local cmd="$2"

  if eval "$cmd" >/dev/null 2>&1; then
    echo -e "  ${GREEN}✓${RESET} $name"
    ((PASSED++))
  else
    echo -e "  ${RED}✗${RESET} $name"
    ((FAILED++))
  fi
}

check_optional() {
  local name="$1"
  local cmd="$2"

  if eval "$cmd" >/dev/null 2>&1; then
    echo -e "  ${GREEN}✓${RESET} $name"
    ((PASSED++))
  else
    echo -e "  ${YELLOW}-${RESET} $name (not running)"
    ((SKIPPED++))
  fi
}

echo ""
echo -e "${BOLD}🗄️  DIB Health Check${RESET}"
echo -e "${CYAN}─────────────────────────────────────────${RESET}"

echo ""
echo -e "${BOLD}Databases${RESET}"
check "PostgreSQL is running" "docker exec dib-postgres pg_isready -U ${POSTGRES_USER:-postgres}"
check "PostgreSQL accepts queries" "docker exec dib-postgres psql -U ${POSTGRES_USER:-postgres} -d ${POSTGRES_DB:-app} -c 'SELECT 1'"
check "MariaDB is running" "docker exec dib-mariadb healthcheck.sh --connect"
check "MariaDB accepts queries" "docker exec dib-mariadb mariadb -u root -p'${MYSQL_ROOT_PASSWORD:-root}' -e 'SELECT 1'"
check "Redis is running" "docker exec dib-redis redis-cli -a '${REDIS_PASSWORD:-redis}' --no-auth-warning ping"
check "Redis accepts commands" "docker exec dib-redis redis-cli -a '${REDIS_PASSWORD:-redis}' --no-auth-warning SET __dib_health_check ok EX 5"
check "ClickHouse is running" "docker exec dib-clickhouse wget --no-verbose --tries=1 --spider http://localhost:8123/ping"
check "ClickHouse accepts queries" "docker exec dib-clickhouse clickhouse-client --user '${CLICKHOUSE_USER:-default}' --password '${CLICKHOUSE_PASSWORD:-clickhouse}' --query 'SELECT 1'"
check_optional "FerretDB is running" "docker inspect --format='{{.State.Status}}' dib-ferretdb 2>/dev/null | grep -q running"

echo ""
echo -e "${BOLD}Web UIs${RESET}"
check_optional "CloudBeaver" "curl -sf http://localhost:${CLOUDBEAVER_PORT:-8978}/status"
check_optional "pgAdmin" "curl -sf http://localhost:${PGADMIN_PORT:-5050}/misc/ping"
check_optional "phpMyAdmin" "curl -sf http://localhost:${PHPMYADMIN_PORT:-8080}/"
check_optional "RedisInsight" "curl -sf http://localhost:${REDISINSIGHT_PORT:-5540}/api/health"
check_optional "ClickHouse Play" "curl -sf http://localhost:${CLICKHOUSE_HTTP_PORT:-8123}/play"
check_optional "Mongo Express" "curl -sf http://localhost:${MONGO_EXPRESS_PORT:-8081}/"

echo ""
echo -e "${BOLD}Monitoring${RESET}"
check_optional "Prometheus" "curl -sf http://localhost:${PROMETHEUS_PORT:-9090}/-/healthy"
check_optional "Grafana" "curl -sf http://localhost:${GRAFANA_PORT:-3002}/api/health"

echo ""
echo -e "${CYAN}─────────────────────────────────────────${RESET}"
echo -e "  ${GREEN}Passed: $PASSED${RESET}  ${RED}Failed: $FAILED${RESET}  ${YELLOW}Skipped: $SKIPPED${RESET}"
echo ""

if [[ $FAILED -gt 0 ]]; then
  exit 1
fi
