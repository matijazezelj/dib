#!/usr/bin/env bash
set -euo pipefail

# ============================================
# DIB → OIB Integration: Connect
# Connects DIB containers to OIB for full observability
# ============================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DIB_DIR="$(dirname "$(dirname "$SCRIPT_DIR")")"
OIB_DIR="${OIB_PATH:-$(dirname "$DIB_DIR")/oib}"

BOLD='\033[1m'
GREEN='\033[32m'
CYAN='\033[36m'
RED='\033[31m'
YELLOW='\033[33m'
RESET='\033[0m'

# ==================== Validation ====================

if [ ! -d "$OIB_DIR" ]; then
  echo -e "${RED}Error: OIB directory not found at $OIB_DIR${RESET}"
  echo "Set OIB_PATH to your OIB installation directory:"
  echo "  make connect-oib OIB_PATH=/path/to/oib"
  exit 1
fi

if ! docker network inspect oib-network >/dev/null 2>&1; then
  echo -e "${RED}Error: oib-network not found. Is OIB installed?${RESET}"
  echo "Run 'make install' in your OIB directory first."
  exit 1
fi

echo -e "${BOLD}🔗 Connecting DIB → OIB${RESET}"
echo ""

# ==================== Network: Connect containers ====================

echo -e "${CYAN}Connecting DIB containers to oib-network...${RESET}"

CONTAINERS=(
  dib-postgres
  dib-mariadb
  dib-redis
  dib-clickhouse
  dib-ferretdb
  dib-postgres-exporter
  dib-mysqld-exporter
  dib-redis-exporter
  dib-clickhouse-exporter
)

connected=0
for container in "${CONTAINERS[@]}"; do
  if docker inspect "$container" >/dev/null 2>&1; then
    if docker inspect "$container" --format='{{range $net, $_ := .NetworkSettings.Networks}}{{$net}} {{end}}' | grep -q "oib-network"; then
      echo -e "  ${YELLOW}-${RESET} $container (already connected)"
    else
      docker network connect oib-network "$container" 2>/dev/null && \
        echo -e "  ${GREEN}✓${RESET} $container" || \
        echo -e "  ${YELLOW}-${RESET} $container (skipped)"
    fi
    connected=$((connected + 1))
  fi
done

if [ "$connected" -eq 0 ]; then
  echo -e "${RED}No DIB containers found. Run 'make install' first.${RESET}"
  exit 1
fi

# ==================== Prometheus: Add scrape targets ====================

echo ""
echo -e "${CYAN}Adding DIB scrape targets to OIB Prometheus...${RESET}"

PROM_CONFIG="$OIB_DIR/metrics/config/prometheus.yml"
MARKER="# DIB - Database in a Box Exporters"

if [ -f "$PROM_CONFIG" ]; then
  if grep -q "$MARKER" "$PROM_CONFIG"; then
    echo -e "  ${YELLOW}-${RESET} Scrape targets already present"
  else
    # Append DIB scrape config
    cat "$SCRIPT_DIR/prometheus-dib.yml" >> "$PROM_CONFIG"
    echo -e "  ${GREEN}✓${RESET} Added DIB exporter targets"
  fi
else
  echo -e "  ${RED}✗${RESET} OIB prometheus.yml not found at $PROM_CONFIG"
fi

# ==================== Grafana: Add datasources ====================

echo ""
echo -e "${CYAN}Adding DIB datasources to OIB Grafana...${RESET}"

GRAFANA_DS_DIR="$OIB_DIR/grafana/provisioning/datasources"

if [ -d "$GRAFANA_DS_DIR" ]; then
  cp "$SCRIPT_DIR/grafana-datasources-dib.yml" "$GRAFANA_DS_DIR/dib.yml"
  echo -e "  ${GREEN}✓${RESET} Added DIB datasources (PostgreSQL, MariaDB, ClickHouse)"
else
  echo -e "  ${RED}✗${RESET} OIB Grafana datasources dir not found"
fi

# ==================== Grafana: Add dashboards ====================

echo ""
echo -e "${CYAN}Adding DIB dashboards to OIB Grafana...${RESET}"

GRAFANA_DASH_DIR="$OIB_DIR/grafana/provisioning/dashboards"

if [ -d "$GRAFANA_DASH_DIR" ]; then
  # Add dashboard provider config
  cp "$SCRIPT_DIR/grafana-dashboards-dib.yml" "$GRAFANA_DASH_DIR/dib.yml"

  # Copy dashboard JSON files
  mkdir -p "$GRAFANA_DASH_DIR/dib"
  if [ -d "$DIB_DIR/grafana/dashboards" ]; then
    cp "$DIB_DIR"/grafana/dashboards/*.json "$GRAFANA_DASH_DIR/dib/" 2>/dev/null && \
      echo -e "  ${GREEN}✓${RESET} Copied $(ls "$DIB_DIR"/grafana/dashboards/*.json 2>/dev/null | wc -l | tr -d ' ') dashboards" || \
      echo -e "  ${YELLOW}-${RESET} No dashboard JSON files found"
  fi
else
  echo -e "  ${RED}✗${RESET} OIB Grafana dashboards dir not found"
fi

# ==================== Reload services ====================

echo ""
echo -e "${CYAN}Reloading OIB services...${RESET}"

# Reload Prometheus config (hot reload via API)
if docker exec oib-prometheus wget -q --spider http://localhost:9090/-/healthy 2>/dev/null; then
  docker exec oib-prometheus kill -HUP 1 2>/dev/null && \
    echo -e "  ${GREEN}✓${RESET} Prometheus config reloaded" || \
    echo -e "  ${YELLOW}-${RESET} Prometheus reload skipped (restart OIB to apply)"
fi

# Restart Grafana to pick up new provisioning
if docker inspect oib-grafana >/dev/null 2>&1; then
  docker restart oib-grafana >/dev/null 2>&1 && \
    echo -e "  ${GREEN}✓${RESET} Grafana restarted" || \
    echo -e "  ${YELLOW}-${RESET} Grafana restart skipped"
fi

# ==================== Summary ====================

echo ""
echo -e "${GREEN}${BOLD}✓ DIB connected to OIB!${RESET}"
echo ""
echo -e "  ${BOLD}What's now available in OIB:${RESET}"
echo "    • Metrics:     DIB database exporters → OIB Prometheus"
echo "    • Logs:        DIB container logs → OIB Loki (auto-collected)"
echo "    • Dashboards:  DIB dashboards in OIB Grafana (DIB folder)"
echo "    • Datasources: Direct DB connections in OIB Grafana"
echo ""
echo -e "  ${BOLD}Open OIB Grafana:${RESET}  http://localhost:3000"
echo ""
