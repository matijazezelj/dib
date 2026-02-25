# Roadmap

This is a living roadmap. Priorities may shift based on feedback and community contributions.

## 0-3 months

- CI/CD pipeline for compose validation and shellcheck
- Connection pooling (PgBouncer for PostgreSQL, ProxySQL for MariaDB)
- Automated backup scheduling with configurable retention
- TLS/SSL support between clients and databases
- Additional Grafana dashboards (query performance, slow query analysis)
- Integration guide for running alongside SIB/OIB/NIB

## 3-6 months

- Read replica setup for PostgreSQL and MariaDB (one-command)
- TimescaleDB extension support for PostgreSQL
- Database proxy/load balancer for multi-replica setups
- Notification outputs for alerts (Slack, Discord, PagerDuty)
- Automated health checks with self-healing restart
- SQLite support via LiteStream for replication

## 6-12 months

- Multi-node ClickHouse cluster setup
- Redis Sentinel / Redis Cluster mode
- Database change data capture (CDC) with Debezium
- Schema diff and drift detection tooling
- Performance benchmarking suite (pgbench, sysbench)
- Kubernetes Helm chart (dib-k8s)
- Web-based admin panel for managing all databases

## How you can help

- Add support for new database engines
- Build Grafana dashboards for specific use cases
- Test on different operating systems and Docker versions
- Write documentation for deployment scenarios
- Report issues and suggest improvements
