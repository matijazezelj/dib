# Adding a Database to DIB

This guide explains how to add a new database engine to DIB.

## Steps

### 1. Create the Compose File

Create a new directory and compose file:

```bash
mkdir newdb
```

Create `newdb/compose.yaml`:

```yaml
services:
  dib-newdb:
    image: newdb-image:latest
    container_name: dib-newdb
    hostname: dib-newdb
    restart: unless-stopped
    ports:
      - "${NEWDB_PORT:-XXXX}:XXXX"
    environment:
      NEWDB_PASSWORD: ${NEWDB_PASSWORD:-newdb}
    volumes:
      - dib-newdb-data:/var/lib/newdb
    healthcheck:
      test: ["CMD", "newdb-health-check"]
      interval: 10s
      timeout: 5s
      retries: 5
    read_only: true
    security_opt:
      - no-new-privileges:true
    cap_drop:
      - ALL
    networks:
      - dib-network

volumes:
  dib-newdb-data:
    name: dib-newdb-data

networks:
  dib-network:
    external: true
```

**Requirements:**
- Container name starts with `dib-`
- Named volume with `dib-` prefix
- Uses external `dib-network`
- Has a health check
- Security hardened (`read_only`, `cap_drop`, `no-new-privileges`)
- Environment variables reference `.env` with defaults

### 2. Update `.env.example`

Add configuration variables:

```bash
# ───── NewDB ─────
NEWDB_VERSION=latest
NEWDB_PORT=XXXX
NEWDB_PASSWORD=newdb
```

### 3. Update the Makefile

Add install/start/stop/logs/shell targets:

```makefile
install-newdb: network ## Install NewDB
	@echo "$(CYAN)Installing NewDB...$(RESET)"
	@$(DOCKER_COMPOSE) -f newdb/compose.yaml up -d
	@echo "$(GREEN)✓ NewDB installed$(RESET)"

start-newdb: ## Start NewDB
	@$(DOCKER_COMPOSE) -f newdb/compose.yaml up -d

stop-newdb: ## Stop NewDB
	@$(DOCKER_COMPOSE) -f newdb/compose.yaml down

logs-newdb: ## Tail NewDB logs
	@docker logs -f dib-newdb --tail 50

shell-newdb: ## Shell into NewDB
	@docker exec -it dib-newdb newdb-cli
```

Update the composite targets (`install`, `start`, `stop`, `uninstall`, `status`) to include the new database.

### 4. Add a WebUI (Optional)

If a web management UI exists for the database:

```bash
mkdir newdb-ui
```

Create `newdb-ui/compose.yaml` following the same patterns as other WebUI compose files.

### 5. Add Monitoring (Optional)

If a Prometheus exporter exists:

1. Add the exporter service to `exporters/compose.yaml`
2. Add the scrape config to `prometheus/prometheus.yml`
3. Create a Grafana dashboard in `grafana/dashboards/newdb-overview.json`
4. Add the datasource to `grafana/provisioning/datasources/datasources.yaml`

### 6. Add Scripts Support

Update these scripts to include the new database:

- `scripts/backup.sh` — Add backup logic
- `scripts/restore.sh` — Add restore logic
- `scripts/connection-strings.sh` — Add connection string output
- `scripts/seed.sh` — Add sample data
- `scripts/health-check.sh` — Add health check

### 7. Add Migrations (Optional)

For SQL databases, create the migration directory:

```bash
mkdir -p migrations/newdb
```

Update `scripts/migrate.sh` to handle the new database's connection string format.

### 8. Update Documentation

- Update `docs/databases.md` with the new database details
- Update `docs/architecture.md` diagram
- Update `README.md` with the new database in the features list

### 9. Update CI

Add the new database to `.github/workflows/ci.yml` smoke tests.

## Checklist

- [ ] `newdb/compose.yaml` created
- [ ] `.env.example` updated
- [ ] Makefile targets added
- [ ] Composite targets updated (install, start, stop, uninstall, status)
- [ ] WebUI added (optional)
- [ ] Prometheus exporter added (optional)
- [ ] Grafana dashboard created (optional)
- [ ] Scripts updated (backup, restore, connection-strings, seed, health-check)
- [ ] Migrations directory created (optional)
- [ ] Documentation updated
- [ ] CI updated
