GREEN  := \033[32m
YELLOW := \033[33m
RED    := \033[31m
CYAN   := \033[36m
RESET  := \033[0m
BOLD   := \033[1m

DOCKER_COMPOSE := docker compose --env-file $(CURDIR)/.env

.DEFAULT_GOAL := help

# ==================== Help ====================

help: ## Show this help message
	@echo ""
	@echo "$(BOLD)🗄️  Database in a Box (DIB)$(RESET)"
	@echo "$(CYAN)One-command database platform with WebUIs and monitoring$(RESET)"
	@echo ""
	@echo "$(BOLD)Usage:$(RESET)  make <target>"
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  $(GREEN)%-28s$(RESET) %s\n", $$1, $$2}'
	@echo ""

# ==================== Network ====================

network: ## Create shared Docker network
	@docker network inspect dib-network >/dev/null 2>&1 || \
		(docker network create dib-network && \
		echo "$(GREEN)✓ Created dib-network$(RESET)")

# ==================== Installation ====================

install: network ## Install all stacks (databases + WebUIs + monitoring)
	@if [ ! -f .env ]; then \
		echo "$(YELLOW)! No .env file found. Creating from .env.example...$(RESET)"; \
		cp .env.example .env; \
	fi
	@# Auto-generate admin passwords for anything still on the placeholder.
	@# The database admin consoles need this as much as Grafana: they reach
	@# every database in the stack, so a known default is a way in.
	@for var in GRAFANA_ADMIN_PASSWORD PGADMIN_DEFAULT_PASSWORD ME_BASICAUTH_PASSWORD; do \
		if grep -qE "^$$var=(CHANGE_ME)?$$" .env 2>/dev/null; then \
			NEW_PASS=$$(openssl rand -base64 18 | tr -d '/+=' | head -c 24); \
			if [ "$$(uname)" = "Darwin" ]; then \
				sed -i '' "s|^$$var=.*|$$var=$$NEW_PASS|" .env; \
			else \
				sed -i "s|^$$var=.*|$$var=$$NEW_PASS|" .env; \
			fi; \
			echo "$(GREEN)✓ Generated $$var$(RESET)"; \
			echo "  Password: $$NEW_PASS"; \
		fi; \
	done
	@echo "  (saved in .env)"
	@$(MAKE) --no-print-directory install-postgres
	@$(MAKE) --no-print-directory install-mariadb
	@$(MAKE) --no-print-directory install-redis
	@$(MAKE) --no-print-directory install-clickhouse
	@$(MAKE) --no-print-directory install-ferretdb
	@$(MAKE) --no-print-directory install-webuis
	@$(MAKE) --no-print-directory install-monitoring
	@echo ""
	@echo "$(GREEN)$(BOLD)✓ DIB installed successfully!$(RESET)"
	@echo ""
	@$(MAKE) --no-print-directory info

install-postgres: network ## Install PostgreSQL
	@echo "$(CYAN)Installing PostgreSQL...$(RESET)"
	@$(DOCKER_COMPOSE) -f postgres/compose.yaml up -d
	@echo "$(GREEN)✓ PostgreSQL installed$(RESET)"

install-mariadb: network ## Install MariaDB
	@echo "$(CYAN)Installing MariaDB...$(RESET)"
	@$(DOCKER_COMPOSE) -f mariadb/compose.yaml up -d
	@echo "$(GREEN)✓ MariaDB installed$(RESET)"

install-redis: network ## Install Redis
	@echo "$(CYAN)Installing Redis...$(RESET)"
	@$(DOCKER_COMPOSE) -f redis/compose.yaml up -d
	@echo "$(GREEN)✓ Redis installed$(RESET)"

install-clickhouse: network ## Install ClickHouse
	@echo "$(CYAN)Installing ClickHouse...$(RESET)"
	@$(DOCKER_COMPOSE) -f clickhouse/compose.yaml up -d
	@echo "$(GREEN)✓ ClickHouse installed$(RESET)"

install-ferretdb: network install-postgres ## Install FerretDB (requires PostgreSQL)
	@echo "$(CYAN)Installing FerretDB...$(RESET)"
	@$(DOCKER_COMPOSE) -f ferretdb/compose.yaml up -d
	@echo "$(GREEN)✓ FerretDB installed$(RESET)"

install-webuis: network ## Install all WebUIs
	@echo "$(CYAN)Installing WebUIs...$(RESET)"
	@$(DOCKER_COMPOSE) -f cloudbeaver/compose.yaml up -d
	@$(DOCKER_COMPOSE) -f pgadmin/compose.yaml up -d 2>/dev/null || echo "$(YELLOW)  ! pgAdmin skipped (PostgreSQL not ready)$(RESET)"
	@$(DOCKER_COMPOSE) -f phpmyadmin/compose.yaml up -d 2>/dev/null || echo "$(YELLOW)  ! phpMyAdmin skipped (MariaDB not ready)$(RESET)"
	@$(DOCKER_COMPOSE) -f redisinsight/compose.yaml up -d
	@$(DOCKER_COMPOSE) -f mongo-express/compose.yaml up -d 2>/dev/null || echo "$(YELLOW)  ! Mongo Express skipped (FerretDB not ready)$(RESET)"
	@echo "$(GREEN)✓ WebUIs installed$(RESET)"

install-monitoring: network ## Install monitoring stack (Prometheus + exporters + Grafana)
	@echo "$(CYAN)Installing monitoring stack...$(RESET)"
	@$(DOCKER_COMPOSE) -f prometheus/compose.yaml up -d
	@$(DOCKER_COMPOSE) -f exporters/compose.yaml up -d 2>/dev/null || echo "$(YELLOW)  ! Some exporters skipped (databases not ready)$(RESET)"
	@$(DOCKER_COMPOSE) -f grafana/compose.yaml up -d
	@echo "$(GREEN)✓ Monitoring installed$(RESET)"

# ==================== Start / Stop / Restart ====================

start: ## Start all stacks
	@echo "$(CYAN)Starting DIB...$(RESET)"
	@$(DOCKER_COMPOSE) -f postgres/compose.yaml up -d
	@$(DOCKER_COMPOSE) -f mariadb/compose.yaml up -d
	@$(DOCKER_COMPOSE) -f redis/compose.yaml up -d
	@$(DOCKER_COMPOSE) -f clickhouse/compose.yaml up -d
	@$(DOCKER_COMPOSE) -f ferretdb/compose.yaml up -d 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f cloudbeaver/compose.yaml up -d
	@$(DOCKER_COMPOSE) -f pgadmin/compose.yaml up -d 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f phpmyadmin/compose.yaml up -d 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f redisinsight/compose.yaml up -d
	@$(DOCKER_COMPOSE) -f mongo-express/compose.yaml up -d 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f prometheus/compose.yaml up -d
	@$(DOCKER_COMPOSE) -f exporters/compose.yaml up -d 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f grafana/compose.yaml up -d
	@echo "$(GREEN)✓ All stacks started$(RESET)"

stop: ## Stop all stacks
	@echo "$(CYAN)Stopping DIB...$(RESET)"
	@$(DOCKER_COMPOSE) -f grafana/compose.yaml down 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f exporters/compose.yaml down 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f prometheus/compose.yaml down 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f mongo-express/compose.yaml down 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f redisinsight/compose.yaml down 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f phpmyadmin/compose.yaml down 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f pgadmin/compose.yaml down 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f cloudbeaver/compose.yaml down 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f ferretdb/compose.yaml down 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f clickhouse/compose.yaml down 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f redis/compose.yaml down 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f mariadb/compose.yaml down 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f postgres/compose.yaml down 2>/dev/null || true
	@echo "$(GREEN)✓ All stacks stopped$(RESET)"

restart: stop start ## Restart all stacks

start-postgres: ## Start PostgreSQL
	@$(DOCKER_COMPOSE) -f postgres/compose.yaml up -d

stop-postgres: ## Stop PostgreSQL
	@$(DOCKER_COMPOSE) -f postgres/compose.yaml down

start-mariadb: ## Start MariaDB
	@$(DOCKER_COMPOSE) -f mariadb/compose.yaml up -d

stop-mariadb: ## Stop MariaDB
	@$(DOCKER_COMPOSE) -f mariadb/compose.yaml down

start-redis: ## Start Redis
	@$(DOCKER_COMPOSE) -f redis/compose.yaml up -d

stop-redis: ## Stop Redis
	@$(DOCKER_COMPOSE) -f redis/compose.yaml down

start-clickhouse: ## Start ClickHouse
	@$(DOCKER_COMPOSE) -f clickhouse/compose.yaml up -d

stop-clickhouse: ## Stop ClickHouse
	@$(DOCKER_COMPOSE) -f clickhouse/compose.yaml down

start-ferretdb: ## Start FerretDB
	@$(DOCKER_COMPOSE) -f ferretdb/compose.yaml up -d

stop-ferretdb: ## Stop FerretDB
	@$(DOCKER_COMPOSE) -f ferretdb/compose.yaml down

start-grafana: ## Start Grafana
	@$(DOCKER_COMPOSE) -f grafana/compose.yaml up -d

stop-grafana: ## Stop Grafana
	@$(DOCKER_COMPOSE) -f grafana/compose.yaml down

# ==================== Uninstall ====================

uninstall: ## Uninstall all stacks and remove volumes
	@echo "$(RED)This will remove all DIB containers and data volumes.$(RESET)"
	@read -p "Are you sure? [y/N] " confirm && \
		[ "$$confirm" = "y" ] || [ "$$confirm" = "Y" ] || (echo "Cancelled." && exit 1)
	@$(DOCKER_COMPOSE) -f grafana/compose.yaml down -v 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f exporters/compose.yaml down -v 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f prometheus/compose.yaml down -v 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f mongo-express/compose.yaml down -v 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f redisinsight/compose.yaml down -v 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f phpmyadmin/compose.yaml down -v 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f pgadmin/compose.yaml down -v 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f cloudbeaver/compose.yaml down -v 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f ferretdb/compose.yaml down -v 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f clickhouse/compose.yaml down -v 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f redis/compose.yaml down -v 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f mariadb/compose.yaml down -v 2>/dev/null || true
	@$(DOCKER_COMPOSE) -f postgres/compose.yaml down -v 2>/dev/null || true
	@docker network rm dib-network 2>/dev/null || true
	@echo "$(GREEN)✓ DIB uninstalled$(RESET)"

# ==================== Status & Health ====================

status: ## Show status of all services
	@echo ""
	@echo "$(BOLD)🗄️  DIB Status$(RESET)"
	@echo "$(CYAN)─────────────────────────────────────────────────$(RESET)"
	@printf "  $(BOLD)%-28s %-12s %s$(RESET)\n" "Service" "Status" "Health"
	@echo "$(CYAN)─────────────────────────────────────────────────$(RESET)"
	@for svc in dib-postgres dib-mariadb dib-redis dib-clickhouse dib-ferretdb \
		dib-cloudbeaver dib-pgadmin dib-phpmyadmin dib-redisinsight dib-mongo-express \
		dib-prometheus dib-grafana \
		dib-postgres-exporter dib-mysqld-exporter dib-redis-exporter dib-clickhouse-exporter; do \
		STATUS=$$(docker inspect --format='{{.State.Status}}' $$svc 2>/dev/null || echo "not found"); \
		HEALTH=$$(docker inspect --format='{{if .State.Health}}{{.State.Health.Status}}{{else}}n/a{{end}}' $$svc 2>/dev/null || echo "n/a"); \
		if [ "$$STATUS" = "running" ]; then \
			if [ "$$HEALTH" = "healthy" ]; then \
				printf "  %-28s $(GREEN)%-12s$(RESET) $(GREEN)✓ %s$(RESET)\n" "$$svc" "$$STATUS" "$$HEALTH"; \
			elif [ "$$HEALTH" = "unhealthy" ]; then \
				printf "  %-28s $(GREEN)%-12s$(RESET) $(RED)✗ %s$(RESET)\n" "$$svc" "$$STATUS" "$$HEALTH"; \
			else \
				printf "  %-28s $(GREEN)%-12s$(RESET) $(YELLOW)- %s$(RESET)\n" "$$svc" "$$STATUS" "$$HEALTH"; \
			fi; \
		elif [ "$$STATUS" = "not found" ]; then \
			printf "  %-28s $(YELLOW)%-12s$(RESET) -\n" "$$svc" "not installed"; \
		else \
			printf "  %-28s $(RED)%-12s$(RESET) -\n" "$$svc" "$$STATUS"; \
		fi; \
	done
	@echo ""

health: ## Quick health check
	@./scripts/health-check.sh

doctor: ## Diagnostic check (ports, Docker, network)
	@echo "$(CYAN)Running diagnostics...$(RESET)"
	@echo ""
	@echo "$(BOLD)Docker$(RESET)"
	@docker --version && echo "  $(GREEN)✓$(RESET) Docker installed" || echo "  $(RED)✗$(RESET) Docker not found"
	@docker compose version && echo "  $(GREEN)✓$(RESET) Docker Compose installed" || echo "  $(RED)✗$(RESET) Docker Compose not found"
	@docker info >/dev/null 2>&1 && echo "  $(GREEN)✓$(RESET) Docker daemon running" || echo "  $(RED)✗$(RESET) Docker daemon not running"
	@echo ""
	@echo "$(BOLD)Network$(RESET)"
	@docker network inspect dib-network >/dev/null 2>&1 && echo "  $(GREEN)✓$(RESET) dib-network exists" || echo "  $(YELLOW)-$(RESET) dib-network not created (run: make network)"
	@echo ""
	@echo "$(BOLD)Configuration$(RESET)"
	@test -f .env && echo "  $(GREEN)✓$(RESET) .env exists" || echo "  $(YELLOW)-$(RESET) .env missing (run: cp .env.example .env)"
	@echo ""
	@$(MAKE) --no-print-directory check-ports

info: ## Show endpoints and access info
	@echo ""
	@echo "$(BOLD)🗄️  DIB Endpoints$(RESET)"
	@echo "$(CYAN)─────────────────────────────────────────────────$(RESET)"
	@set -a; . ./.env 2>/dev/null || true; set +a; \
	echo ""; \
	echo "  $(BOLD)Databases$(RESET)"; \
	echo "    PostgreSQL:     localhost:$${POSTGRES_PORT:-5432}"; \
	echo "    MariaDB:        localhost:$${MYSQL_PORT:-3306}"; \
	echo "    Redis:          localhost:$${REDIS_PORT:-6379}"; \
	echo "    ClickHouse:     localhost:$${CLICKHOUSE_HTTP_PORT:-8123} (HTTP) / localhost:$${CLICKHOUSE_NATIVE_PORT:-9000} (native)"; \
	echo "    FerretDB:       localhost:$${FERRETDB_PORT:-27017} (MongoDB wire)"; \
	echo ""; \
	echo "  $(BOLD)Web UIs$(RESET)"; \
	echo "    CloudBeaver:    http://localhost:$${CLOUDBEAVER_PORT:-8978}"; \
	echo "    pgAdmin:        http://localhost:$${PGADMIN_PORT:-5050}"; \
	echo "    phpMyAdmin:     http://localhost:$${PHPMYADMIN_PORT:-8080}"; \
	echo "    RedisInsight:   http://localhost:$${REDISINSIGHT_PORT:-5540}"; \
	echo "    Mongo Express:  http://localhost:$${MONGO_EXPRESS_PORT:-8081}"; \
	echo "    ClickHouse Play: http://localhost:$${CLICKHOUSE_HTTP_PORT:-8123}/play"; \
	echo ""; \
	echo "  $(BOLD)Monitoring$(RESET)"; \
	echo "    Grafana:        http://localhost:$${GRAFANA_PORT:-3002}"; \
	echo "    Prometheus:     http://localhost:$${PROMETHEUS_PORT:-9090}"; \
	echo ""; \
	echo "  $(BOLD)Credentials$(RESET)"; \
	echo "    Grafana:        admin / $${GRAFANA_ADMIN_PASSWORD:-check .env}"; \
	echo "    pgAdmin:        $${PGADMIN_DEFAULT_EMAIL:-admin@local.dev} / $${PGADMIN_DEFAULT_PASSWORD:-admin}"; \
	echo "    Mongo Express:  $${ME_BASICAUTH_USERNAME:-admin} / $${ME_BASICAUTH_PASSWORD:-admin}"; \
	echo ""

connection-strings: ## Print connection strings for all databases
	@./scripts/connection-strings.sh

# ==================== Logs ====================

logs: ## Tail logs from all database services
	@echo "$(CYAN)Tailing database logs (Ctrl+C to stop)...$(RESET)"
	@docker logs -f dib-postgres --tail 10 2>/dev/null &
	@docker logs -f dib-mariadb --tail 10 2>/dev/null &
	@docker logs -f dib-redis --tail 10 2>/dev/null &
	@docker logs -f dib-clickhouse --tail 10 2>/dev/null &
	@wait

logs-postgres: ## Tail PostgreSQL logs
	@docker logs -f dib-postgres --tail 50

logs-mariadb: ## Tail MariaDB logs
	@docker logs -f dib-mariadb --tail 50

logs-redis: ## Tail Redis logs
	@docker logs -f dib-redis --tail 50

logs-clickhouse: ## Tail ClickHouse logs
	@docker logs -f dib-clickhouse --tail 50

logs-ferretdb: ## Tail FerretDB logs
	@docker logs -f dib-ferretdb --tail 50

logs-grafana: ## Tail Grafana logs
	@docker logs -f dib-grafana --tail 50

# ==================== Shell Access ====================

shell-postgres: ## Shell into PostgreSQL (psql)
	@docker exec -it dib-postgres psql -U $${POSTGRES_USER:-postgres} -d $${POSTGRES_DB:-app}

shell-mariadb: ## Shell into MariaDB (mariadb)
	@docker exec -it dib-mariadb mariadb -u root -p$${MYSQL_ROOT_PASSWORD:-root} $${MYSQL_DATABASE:-app}

shell-redis: ## Shell into Redis (redis-cli)
	@docker exec -it dib-redis redis-cli -a $${REDIS_PASSWORD:-redis} --no-auth-warning

shell-clickhouse: ## Shell into ClickHouse (clickhouse-client)
	@docker exec -it dib-clickhouse clickhouse-client --user $${CLICKHOUSE_USER:-default} --password $${CLICKHOUSE_PASSWORD:-clickhouse}

# ==================== Data Management ====================

demo: ## Seed sample data into all databases
	@./scripts/seed.sh

backup: ## Backup all databases
	@./scripts/backup.sh all

backup-postgres: ## Backup PostgreSQL only
	@./scripts/backup.sh postgres

backup-mariadb: ## Backup MariaDB only
	@./scripts/backup.sh mariadb

backup-redis: ## Backup Redis only
	@./scripts/backup.sh redis

backup-clickhouse: ## Backup ClickHouse only
	@./scripts/backup.sh clickhouse

restore: ## Restore a database (usage: make restore DB=postgres FILE=backups/...)
	@if [ -z "$(DB)" ] || [ -z "$(FILE)" ]; then \
		echo "$(RED)Usage: make restore DB=postgres FILE=backups/postgres_20260224.sql.gz$(RESET)"; \
		echo ""; \
		./scripts/restore.sh --help; \
		exit 1; \
	fi
	@./scripts/restore.sh $(DB) $(FILE)

migrate: ## Run migrations (usage: make migrate ACTION=up DB=postgres)
	@if [ -z "$(ACTION)" ] || [ -z "$(DB)" ]; then \
		echo "$(RED)Usage: make migrate ACTION=up DB=postgres$(RESET)"; \
		echo ""; \
		./scripts/migrate.sh --help; \
		exit 1; \
	fi
	@./scripts/migrate.sh $(ACTION) $(DB)

# ==================== Open WebUIs ====================

open: ## Open CloudBeaver in browser
	@set -a; . ./.env 2>/dev/null || true; set +a; \
	open "http://localhost:$${CLOUDBEAVER_PORT:-8978}" 2>/dev/null || \
	xdg-open "http://localhost:$${CLOUDBEAVER_PORT:-8978}" 2>/dev/null || \
	echo "Open http://localhost:$${CLOUDBEAVER_PORT:-8978}"

open-pgadmin: ## Open pgAdmin in browser
	@set -a; . ./.env 2>/dev/null || true; set +a; \
	open "http://localhost:$${PGADMIN_PORT:-5050}" 2>/dev/null || \
	xdg-open "http://localhost:$${PGADMIN_PORT:-5050}" 2>/dev/null || \
	echo "Open http://localhost:$${PGADMIN_PORT:-5050}"

open-phpmyadmin: ## Open phpMyAdmin in browser
	@set -a; . ./.env 2>/dev/null || true; set +a; \
	open "http://localhost:$${PHPMYADMIN_PORT:-8080}" 2>/dev/null || \
	xdg-open "http://localhost:$${PHPMYADMIN_PORT:-8080}" 2>/dev/null || \
	echo "Open http://localhost:$${PHPMYADMIN_PORT:-8080}"

open-redisinsight: ## Open RedisInsight in browser
	@set -a; . ./.env 2>/dev/null || true; set +a; \
	open "http://localhost:$${REDISINSIGHT_PORT:-5540}" 2>/dev/null || \
	xdg-open "http://localhost:$${REDISINSIGHT_PORT:-5540}" 2>/dev/null || \
	echo "Open http://localhost:$${REDISINSIGHT_PORT:-5540}"

open-mongo-express: ## Open Mongo Express in browser
	@set -a; . ./.env 2>/dev/null || true; set +a; \
	open "http://localhost:$${MONGO_EXPRESS_PORT:-8081}" 2>/dev/null || \
	xdg-open "http://localhost:$${MONGO_EXPRESS_PORT:-8081}" 2>/dev/null || \
	echo "Open http://localhost:$${MONGO_EXPRESS_PORT:-8081}"

open-clickhouse-play: ## Open ClickHouse Play UI in browser
	@set -a; . ./.env 2>/dev/null || true; set +a; \
	open "http://localhost:$${CLICKHOUSE_HTTP_PORT:-8123}/play" 2>/dev/null || \
	xdg-open "http://localhost:$${CLICKHOUSE_HTTP_PORT:-8123}/play" 2>/dev/null || \
	echo "Open http://localhost:$${CLICKHOUSE_HTTP_PORT:-8123}/play"

open-grafana: ## Open Grafana in browser
	@set -a; . ./.env 2>/dev/null || true; set +a; \
	open "http://localhost:$${GRAFANA_PORT:-3002}" 2>/dev/null || \
	xdg-open "http://localhost:$${GRAFANA_PORT:-3002}" 2>/dev/null || \
	echo "Open http://localhost:$${GRAFANA_PORT:-3002}"

# ==================== Utilities ====================

ps: ## Show running DIB containers
	@docker ps --filter "name=dib-" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

check-ports: ## Check if required ports are available
	@echo "$(CYAN)Checking port availability...$(RESET)"
	@set -a; . ./.env 2>/dev/null || true; set +a; \
	for port in \
		$${POSTGRES_PORT:-5432} \
		$${MYSQL_PORT:-3306} \
		$${REDIS_PORT:-6379} \
		$${CLICKHOUSE_HTTP_PORT:-8123} \
		$${CLICKHOUSE_NATIVE_PORT:-9000} \
		$${FERRETDB_PORT:-27017} \
		$${CLOUDBEAVER_PORT:-8978} \
		$${PGADMIN_PORT:-5050} \
		$${PHPMYADMIN_PORT:-8080} \
		$${REDISINSIGHT_PORT:-5540} \
		$${MONGO_EXPRESS_PORT:-8081} \
		$${GRAFANA_PORT:-3002} \
		$${PROMETHEUS_PORT:-9090}; do \
		if lsof -i :$$port >/dev/null 2>&1; then \
			echo "  $(RED)✗$(RESET) Port $$port is in use"; \
		else \
			echo "  $(GREEN)✓$(RESET) Port $$port is available"; \
		fi; \
	done

validate: ## Validate configuration files
	@echo "$(CYAN)Validating configuration...$(RESET)"
	@test -f .env && echo "  $(GREEN)✓$(RESET) .env exists" || echo "  $(RED)✗$(RESET) .env missing (run: cp .env.example .env)"
	@test -f postgres/compose.yaml && echo "  $(GREEN)✓$(RESET) postgres/compose.yaml exists" || echo "  $(RED)✗$(RESET) postgres/compose.yaml missing"
	@test -f mariadb/compose.yaml && echo "  $(GREEN)✓$(RESET) mariadb/compose.yaml exists" || echo "  $(RED)✗$(RESET) mariadb/compose.yaml missing"
	@test -f redis/compose.yaml && echo "  $(GREEN)✓$(RESET) redis/compose.yaml exists" || echo "  $(RED)✗$(RESET) redis/compose.yaml missing"
	@test -f clickhouse/compose.yaml && echo "  $(GREEN)✓$(RESET) clickhouse/compose.yaml exists" || echo "  $(RED)✗$(RESET) clickhouse/compose.yaml missing"
	@test -f ferretdb/compose.yaml && echo "  $(GREEN)✓$(RESET) ferretdb/compose.yaml exists" || echo "  $(RED)✗$(RESET) ferretdb/compose.yaml missing"
	@test -f grafana/compose.yaml && echo "  $(GREEN)✓$(RESET) grafana/compose.yaml exists" || echo "  $(RED)✗$(RESET) grafana/compose.yaml missing"
	@test -f prometheus/prometheus.yml && echo "  $(GREEN)✓$(RESET) prometheus/prometheus.yml exists" || echo "  $(RED)✗$(RESET) prometheus/prometheus.yml missing"

clean: ## Remove stopped containers and unused images
	@docker container prune -f --filter "label=com.docker.compose.project=dib" 2>/dev/null || true
	@docker image prune -f 2>/dev/null || true
	@echo "$(GREEN)✓ Cleaned up$(RESET)"

# ==================== PostgreSQL HA (Patroni) ====================

POSTGRES_HA_COMPOSE := docker compose --env-file $(CURDIR)/.env -f examples/replication/postgres-ha/compose.yaml

install-postgres-ha: network ## Install PostgreSQL HA cluster (Patroni + etcd + HAProxy)
	@echo "$(CYAN)Installing PostgreSQL HA cluster...$(RESET)"
	@echo "  This deploys: 3x etcd, 3x Patroni+PostgreSQL, 1x HAProxy"
	@$(POSTGRES_HA_COMPOSE) up -d
	@echo ""
	@echo "$(YELLOW)Waiting for cluster initialization (~30s)...$(RESET)"
	@sleep 30
	@echo ""
	@$(MAKE) --no-print-directory status-postgres-ha
	@echo ""
	@echo "$(GREEN)$(BOLD)✓ PostgreSQL HA cluster installed$(RESET)"
	@echo ""
	@echo "  $(BOLD)Endpoints:$(RESET)"
	@echo "    Primary (RW):  localhost:5000"
	@echo "    Replicas (RO): localhost:5001"
	@echo "    HAProxy Stats: http://localhost:7000"
	@echo ""
	@echo "  $(BOLD)Connect:$(RESET)"
	@echo "    psql -h localhost -p 5000 -U postgres"
	@echo ""

start-postgres-ha: ## Start PostgreSQL HA cluster
	@$(POSTGRES_HA_COMPOSE) up -d

stop-postgres-ha: ## Stop PostgreSQL HA cluster
	@$(POSTGRES_HA_COMPOSE) down

uninstall-postgres-ha: ## Uninstall PostgreSQL HA cluster and remove volumes
	@echo "$(RED)This will remove the PostgreSQL HA cluster and all data.$(RESET)"
	@read -p "Are you sure? [y/N] " confirm && \
		[ "$$confirm" = "y" ] || [ "$$confirm" = "Y" ] || (echo "Cancelled." && exit 1)
	@$(POSTGRES_HA_COMPOSE) down -v
	@echo "$(GREEN)✓ PostgreSQL HA cluster uninstalled$(RESET)"

status-postgres-ha: ## Show PostgreSQL HA cluster status
	@echo ""
	@echo "$(BOLD)🐘 PostgreSQL HA Cluster Status$(RESET)"
	@echo "$(CYAN)─────────────────────────────────────────────────$(RESET)"
	@docker exec dib-patroni1 patronictl list 2>/dev/null || echo "$(YELLOW)Cluster not ready yet. Wait a moment and try again.$(RESET)"
	@echo ""

logs-postgres-ha: ## Tail PostgreSQL HA cluster logs
	@echo "$(CYAN)Tailing Patroni logs (Ctrl+C to stop)...$(RESET)"
	@docker logs -f dib-patroni1 --tail 50

logs-haproxy: ## Tail HAProxy logs
	@docker logs -f dib-haproxy --tail 50

shell-postgres-ha: ## Shell into PostgreSQL HA primary via HAProxy
	@docker exec -it dib-patroni1 psql -h dib-haproxy -p 5000 -U postgres

switchover-postgres-ha: ## Perform a planned switchover to another node
	@echo "$(CYAN)Initiating switchover...$(RESET)"
	@docker exec -it dib-patroni1 patronictl switchover --force
	@echo ""
	@$(MAKE) --no-print-directory status-postgres-ha

failover-postgres-ha: ## Simulate failover by stopping the current leader
	@LEADER=$$(docker exec dib-patroni1 patronictl list -f json 2>/dev/null | grep -o '"Member": "[^"]*"' | head -1 | cut -d'"' -f4); \
	if [ -z "$$LEADER" ]; then \
		echo "$(RED)Could not determine leader$(RESET)"; \
		exit 1; \
	fi; \
	echo "$(YELLOW)Stopping current leader: dib-$$LEADER$(RESET)"; \
	docker stop dib-$$LEADER; \
	echo "$(CYAN)Waiting for failover (~15s)...$(RESET)"; \
	sleep 15; \
	$(MAKE) --no-print-directory status-postgres-ha; \
	echo ""; \
	echo "$(GREEN)Restart the stopped node with: docker start dib-$$LEADER$(RESET)"

open-haproxy: ## Open HAProxy stats in browser
	@open "http://localhost:7000" 2>/dev/null || \
	xdg-open "http://localhost:7000" 2>/dev/null || \
	echo "Open http://localhost:7000"

# ==================== OIB Integration ====================

connect-oib: ## Connect DIB to OIB for observability (logs, metrics, dashboards)
	@OIB_PATH="$(OIB_PATH)" ./integrations/oib/connect.sh

disconnect-oib: ## Disconnect DIB from OIB
	@OIB_PATH="$(OIB_PATH)" ./integrations/oib/disconnect.sh

.PHONY: help network \
	install install-postgres install-mariadb install-redis install-clickhouse install-ferretdb install-webuis install-monitoring \
	start stop restart \
	start-postgres stop-postgres start-mariadb stop-mariadb start-redis stop-redis \
	start-clickhouse stop-clickhouse start-ferretdb stop-ferretdb start-grafana stop-grafana \
	uninstall \
	status health doctor info connection-strings \
	logs logs-postgres logs-mariadb logs-redis logs-clickhouse logs-ferretdb logs-grafana \
	shell-postgres shell-mariadb shell-redis shell-clickhouse \
	demo backup backup-postgres backup-mariadb backup-redis backup-clickhouse restore migrate \
	open open-pgadmin open-phpmyadmin open-redisinsight open-mongo-express open-clickhouse-play open-grafana \
	ps check-ports validate clean \
	install-postgres-ha start-postgres-ha stop-postgres-ha uninstall-postgres-ha \
	status-postgres-ha logs-postgres-ha logs-haproxy shell-postgres-ha \
	switchover-postgres-ha failover-postgres-ha open-haproxy \
	connect-oib disconnect-oib
