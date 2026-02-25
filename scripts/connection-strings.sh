#!/usr/bin/env bash
set -euo pipefail

# ============================================
# DIB Connection Strings
# Print connection strings for all databases
# ============================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# Load environment
if [[ -f "$PROJECT_DIR/.env" ]]; then
  set -a; source "$PROJECT_DIR/.env"; set +a
fi

BOLD='\033[1m'
CYAN='\033[36m'
GREEN='\033[32m'
YELLOW='\033[33m'
RESET='\033[0m'

PG_USER="${POSTGRES_USER:-postgres}"
PG_PASS="${POSTGRES_PASSWORD:-postgres}"
PG_DB="${POSTGRES_DB:-app}"
PG_PORT="${POSTGRES_PORT:-5432}"

MY_USER="${MYSQL_USER:-app}"
MY_PASS="${MYSQL_PASSWORD:-app}"
MY_ROOT_PASS="${MYSQL_ROOT_PASSWORD:-root}"
MY_DB="${MYSQL_DATABASE:-app}"
MY_PORT="${MYSQL_PORT:-3306}"

RD_PASS="${REDIS_PASSWORD:-redis}"
RD_PORT="${REDIS_PORT:-6379}"

CH_USER="${CLICKHOUSE_USER:-default}"
CH_PASS="${CLICKHOUSE_PASSWORD:-clickhouse}"
CH_DB="${CLICKHOUSE_DB:-app}"
CH_HTTP="${CLICKHOUSE_HTTP_PORT:-8123}"
CH_NATIVE="${CLICKHOUSE_NATIVE_PORT:-9000}"

FB_PORT="${FERRETDB_PORT:-27017}"

echo ""
echo -e "${BOLD}🗄️  DIB Connection Strings${RESET}"
echo ""

echo -e "${BOLD}${CYAN}━━━ PostgreSQL ━━━${RESET}"
echo -e "  ${GREEN}URI:${RESET}      postgresql://${PG_USER}:${PG_PASS}@localhost:${PG_PORT}/${PG_DB}"
echo -e "  ${GREEN}CLI:${RESET}      psql -h localhost -p ${PG_PORT} -U ${PG_USER} -d ${PG_DB}"
echo -e "  ${GREEN}Docker:${RESET}   docker exec -it dib-postgres psql -U ${PG_USER} -d ${PG_DB}"
echo -e "  ${GREEN}Python:${RESET}   psycopg2.connect('host=localhost port=${PG_PORT} dbname=${PG_DB} user=${PG_USER} password=${PG_PASS}')"
echo -e "  ${GREEN}Node.js:${RESET}  new Pool({ host: 'localhost', port: ${PG_PORT}, database: '${PG_DB}', user: '${PG_USER}', password: '${PG_PASS}' })"
echo -e "  ${GREEN}Go:${RESET}       sql.Open(\"postgres\", \"postgres://${PG_USER}:${PG_PASS}@localhost:${PG_PORT}/${PG_DB}?sslmode=disable\")"
echo -e "  ${GREEN}Java:${RESET}     jdbc:postgresql://localhost:${PG_PORT}/${PG_DB}"
echo ""

echo -e "${BOLD}${CYAN}━━━ MariaDB ━━━${RESET}"
echo -e "  ${GREEN}URI:${RESET}      mysql://${MY_USER}:${MY_PASS}@localhost:${MY_PORT}/${MY_DB}"
echo -e "  ${GREEN}CLI:${RESET}      mariadb -h localhost -P ${MY_PORT} -u ${MY_USER} -p${MY_PASS} ${MY_DB}"
echo -e "  ${GREEN}Docker:${RESET}   docker exec -it dib-mariadb mariadb -u ${MY_USER} -p${MY_PASS} ${MY_DB}"
echo -e "  ${GREEN}Python:${RESET}   pymysql.connect(host='localhost', port=${MY_PORT}, user='${MY_USER}', password='${MY_PASS}', database='${MY_DB}')"
echo -e "  ${GREEN}Node.js:${RESET}  mysql.createConnection({ host: 'localhost', port: ${MY_PORT}, user: '${MY_USER}', password: '${MY_PASS}', database: '${MY_DB}' })"
echo -e "  ${GREEN}Go:${RESET}       sql.Open(\"mysql\", \"${MY_USER}:${MY_PASS}@tcp(localhost:${MY_PORT})/${MY_DB}\")"
echo -e "  ${GREEN}Java:${RESET}     jdbc:mariadb://localhost:${MY_PORT}/${MY_DB}"
echo ""

echo -e "${BOLD}${CYAN}━━━ Redis ━━━${RESET}"
echo -e "  ${GREEN}URI:${RESET}      redis://:${RD_PASS}@localhost:${RD_PORT}"
echo -e "  ${GREEN}CLI:${RESET}      redis-cli -h localhost -p ${RD_PORT} -a ${RD_PASS}"
echo -e "  ${GREEN}Docker:${RESET}   docker exec -it dib-redis redis-cli -a ${RD_PASS}"
echo -e "  ${GREEN}Python:${RESET}   redis.Redis(host='localhost', port=${RD_PORT}, password='${RD_PASS}')"
echo -e "  ${GREEN}Node.js:${RESET}  new Redis({ host: 'localhost', port: ${RD_PORT}, password: '${RD_PASS}' })"
echo -e "  ${GREEN}Go:${RESET}       redis.NewClient(&redis.Options{Addr: \"localhost:${RD_PORT}\", Password: \"${RD_PASS}\"})"
echo ""

echo -e "${BOLD}${CYAN}━━━ ClickHouse ━━━${RESET}"
echo -e "  ${GREEN}HTTP:${RESET}     http://${CH_USER}:${CH_PASS}@localhost:${CH_HTTP}/"
echo -e "  ${GREEN}Native:${RESET}   clickhouse://${CH_USER}:${CH_PASS}@localhost:${CH_NATIVE}/${CH_DB}"
echo -e "  ${GREEN}CLI:${RESET}      clickhouse-client --host localhost --port ${CH_NATIVE} --user ${CH_USER} --password ${CH_PASS}"
echo -e "  ${GREEN}Docker:${RESET}   docker exec -it dib-clickhouse clickhouse-client --user ${CH_USER} --password ${CH_PASS}"
echo -e "  ${GREEN}Play UI:${RESET}  http://localhost:${CH_HTTP}/play"
echo -e "  ${GREEN}Python:${RESET}   clickhouse_connect.get_client(host='localhost', port=${CH_HTTP}, username='${CH_USER}', password='${CH_PASS}')"
echo -e "  ${GREEN}Go:${RESET}       clickhouse.Open(&clickhouse.Options{Addr: []string{\"localhost:${CH_NATIVE}\"}, Auth: clickhouse.Auth{Username: \"${CH_USER}\", Password: \"${CH_PASS}\"}})"
echo -e "  ${GREEN}Java:${RESET}     jdbc:clickhouse://localhost:${CH_HTTP}/${CH_DB}"
echo ""

echo -e "${BOLD}${CYAN}━━━ FerretDB (MongoDB-compatible) ━━━${RESET}"
echo -e "  ${GREEN}URI:${RESET}      mongodb://localhost:${FB_PORT}/"
echo -e "  ${GREEN}CLI:${RESET}      mongosh mongodb://localhost:${FB_PORT}/"
echo -e "  ${GREEN}Python:${RESET}   pymongo.MongoClient('mongodb://localhost:${FB_PORT}/')"
echo -e "  ${GREEN}Node.js:${RESET}  new MongoClient('mongodb://localhost:${FB_PORT}/')"
echo -e "  ${GREEN}Go:${RESET}       mongo.Connect(ctx, options.Client().ApplyURI(\"mongodb://localhost:${FB_PORT}/\"))"
echo ""
