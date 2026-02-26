#!/usr/bin/env bash
set -euo pipefail

# ============================================
# DIB → OIB Integration: Disconnect
# Removes DIB from OIB observability stack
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

echo -e "${BOLD}🔌 Disconnecting DIB from OIB${RESET}"
echo ""

# ==================== Network: Disconnect containers ====================

echo -e "${CYAN}Disconnecting DIB containers from oib-network...${RESET}"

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

for container in "${CONTAINERS[@]}"; do
  if docker inspect "$container" >/dev/null 2>&1; then
    if docker inspect "$container" --format='{{range $net, $_ := .NetworkSettings.Networks}}{{$net}} {{end}}' | grep -q "oib-network"; then
      docker network disconnect oib-network "$container" 2>/dev/null && \
        echo -e "  ${GREEN}✓${RESET} $container" || \
        echo -e "  ${YELLOW}-${RESET} $container (skipped)"
    fi
  fi
done

# ==================== Prometheus: Remove scrape targets ====================

echo ""
echo -e "${CYAN}Removing DIB scrape targets from OIB Prometheus...${RESET}"

PROM_CONFIG="$OIB_DIR/metrics/config/prometheus.yml"
MARKER_START="# DIB (Database in a Box) scrape targets for OIB Prometheus"
MARKER_SECTION="# DIB - Database in a Box Exporters"

if [ -f "$PROM_CONFIG" ]; then
  if grep -q "$MARKER_SECTION" "$PROM_CONFIG"; then
    # Remove everything from the DIB comment block to end of file (DIB targets are appended)
    if [[ "$(uname)" == "Darwin" ]]; then
      sed -i '' "/$MARKER_START/,\$d" "$PROM_CONFIG"
    else
      sed -i "/$MARKER_START/,\$d" "$PROM_CONFIG"
    fi
    echo -e "  ${GREEN}✓${RESET} Removed DIB scrape targets"
  else
    echo -e "  ${YELLOW}-${RESET} No DIB targets found"
  fi
else
  echo -e "  ${YELLOW}-${RESET} OIB prometheus.yml not found"
fi

# ==================== Grafana: Remove datasources ====================

echo ""
echo -e "${CYAN}Removing DIB datasources from OIB Grafana...${RESET}"

GRAFANA_DS="$OIB_DIR/grafana/provisioning/datasources/dib.yml"
if [ -f "$GRAFANA_DS" ]; then
  rm "$GRAFANA_DS"
  echo -e "  ${GREEN}✓${RESET} Removed DIB datasources"
else
  echo -e "  ${YELLOW}-${RESET} No DIB datasources found"
fi

# ==================== Grafana: Remove dashboards ====================

echo ""
echo -e "${CYAN}Removing DIB dashboards from OIB Grafana...${RESET}"

GRAFANA_DASH_DIR="$OIB_DIR/grafana/provisioning/dashboards"

if [ -f "$GRAFANA_DASH_DIR/dib.yml" ]; then
  rm "$GRAFANA_DASH_DIR/dib.yml"
  echo -e "  ${GREEN}✓${RESET} Removed DIB dashboard provider"
fi

if [ -d "$GRAFANA_DASH_DIR/dib" ]; then
  rm -rf "$GRAFANA_DASH_DIR/dib"
  echo -e "  ${GREEN}✓${RESET} Removed DIB dashboard files"
fi

# ==================== Reload services ====================

echo ""
echo -e "${CYAN}Reloading OIB services...${RESET}"

if docker exec oib-prometheus wget -q --spider http://localhost:9090/-/healthy 2>/dev/null; then
  docker exec oib-prometheus kill -HUP 1 2>/dev/null && \
    echo -e "  ${GREEN}✓${RESET} Prometheus config reloaded" || true
fi

if docker inspect oib-grafana >/dev/null 2>&1; then
  docker restart oib-grafana >/dev/null 2>&1 && \
    echo -e "  ${GREEN}✓${RESET} Grafana restarted" || true
fi

# ==================== Done ====================

echo ""
echo -e "${GREEN}${BOLD}✓ DIB disconnected from OIB${RESET}"
echo ""
