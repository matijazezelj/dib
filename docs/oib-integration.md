# OIB Integration

Connect DIB to [OIB (Observability in a Box)](https://github.com/matijazezelj/oib) for full-stack observability: centralized logs, metrics, dashboards, and direct database access — all in OIB's Grafana.

## What You Get

| Signal | How It Works |
|--------|-------------|
| **Metrics** | DIB database exporters are scraped by OIB's Prometheus |
| **Logs** | OIB's Alloy auto-collects all DIB container logs into Loki |
| **Dashboards** | DIB's Grafana dashboards appear in OIB Grafana under a "DIB" folder |
| **Datasources** | Direct PostgreSQL, MariaDB, and ClickHouse connections in OIB Grafana |

## Prerequisites

- DIB installed and running (`make install`)
- OIB installed and running (in a sibling directory by default: `../oib`)

## Connect

```bash
# Default: assumes OIB is at ../oib
make connect-oib

# Custom OIB path
make connect-oib OIB_PATH=/path/to/oib
```

This will:
1. Connect all DIB containers to `oib-network`
2. Add DIB exporter scrape targets to OIB's Prometheus
3. Add DIB database datasources to OIB's Grafana
4. Copy DIB dashboards into OIB's Grafana
5. Reload Prometheus and restart Grafana

After connecting, open OIB Grafana at `http://localhost:3000` and look for the **DIB** dashboard folder and **DIB** datasources.

> **Note:** Container logs are collected automatically by OIB's Alloy via the Docker socket — no configuration needed. Query them in Grafana → Explore → Loki with `{container_name=~"dib-.*"}`.

## Disconnect

```bash
make disconnect-oib

# Custom OIB path
make disconnect-oib OIB_PATH=/path/to/oib
```

This reverses all changes: disconnects containers from `oib-network`, removes scrape targets, datasources, and dashboards from OIB.

## Architecture

```
┌─────────────────────────────────┐     ┌─────────────────────────────────┐
│            DIB                  │     │            OIB                  │
│                                 │     │                                 │
│  ┌──────────┐  ┌──────────┐    │     │  ┌───────────┐  ┌──────────┐   │
│  │ Postgres │  │ MariaDB  │    │     │  │Prometheus │←─│ Alloy    │   │
│  └────┬─────┘  └────┬─────┘    │     │  │  (scrape) │  │(metrics) │   │
│       │              │         │     │  └─────┬─────┘  └──────────┘   │
│  ┌────┴─────┐  ┌────┴─────┐   │     │        │                        │
│  │ PG       │  │ MySQL    │   ├─────┤        ▼                        │
│  │ Exporter │  │ Exporter │   │ oib │  ┌───────────┐  ┌──────────┐   │
│  └──────────┘  └──────────┘   │ net │  │  Grafana  │←─│  Loki    │   │
│                                │     │  │(dashboards│  │  (logs)  │   │
│  ┌──────────┐  ┌──────────┐   │     │  │datasources│  └──────────┘   │
│  │  Redis   │  │ClickHouse│   │     │  └───────────┘                  │
│  └────┬─────┘  └────┬─────┘   │     │                                 │
│  ┌────┴─────┐  ┌────┴─────┐   │     │  ┌──────────┐  ┌──────────┐   │
│  │ Redis    │  │ CH       │   │     │  │  Tempo   │  │Pyroscope │   │
│  │ Exporter │  │ Exporter │   │     │  │ (traces) │  │(profiles)│   │
│  └──────────┘  └──────────┘   │     │  └──────────┘  └──────────┘   │
└─────────────────────────────────┘     └─────────────────────────────────┘
```

## Troubleshooting

**OIB not found:**
```
Error: OIB directory not found at ../oib
```
Set `OIB_PATH` to your OIB directory: `make connect-oib OIB_PATH=/path/to/oib`

**oib-network not found:**
```
Error: oib-network not found. Is OIB installed?
```
Install OIB first: `cd ../oib && make install`

**No DIB containers found:**
Install DIB first: `make install`

**Prometheus not scraping DIB targets:**
Check that OIB Prometheus can reach DIB exporters: `docker exec oib-prometheus wget -q -O- http://dib-postgres-exporter:9187/metrics | head`
