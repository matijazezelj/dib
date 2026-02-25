# Contributing to DIB

Thanks for your interest in contributing to Database in a Box.

## Getting Started

1. Fork the repository
2. Clone your fork: `git clone https://github.com/matijazezelj/dib.git`
3. Create a branch: `git checkout -b feature/your-feature`
4. Make your changes
5. Test: `make validate && make install && make health`
6. Commit and push
7. Open a pull request

## Development Setup

```bash
cp .env.example .env
make install
make status
make demo
```

## Project Structure

```
dib/
├── postgres/       - PostgreSQL database
├── mariadb/        - MariaDB database
├── redis/          - Redis key-value store
├── clickhouse/     - ClickHouse analytics database
├── ferretdb/       - FerretDB (MongoDB-compatible)
├── cloudbeaver/    - CloudBeaver universal DB UI
├── pgadmin/        - pgAdmin for PostgreSQL
├── phpmyadmin/     - phpMyAdmin for MariaDB
├── redisinsight/   - RedisInsight for Redis
├── mongo-express/  - Mongo Express for FerretDB
├── grafana/        - Monitoring dashboards
├── prometheus/     - Metrics collection
├── exporters/      - Database metric exporters
├── scripts/        - Automation scripts
├── migrations/     - Schema migration examples
├── docs/           - Documentation
└── examples/       - Example configurations
```

## Types of Contributions

### Database Support
- Add new database engines (see `docs/adding-a-database.md`)
- Improve default configurations for existing databases
- Add replication examples

### Grafana Dashboards
- Export as JSON from Grafana UI
- Place in `grafana/dashboards/`
- Use `dib-` prefix for dashboard UIDs
- Use Prometheus datasource for metrics

### Automation Scripts
- Add scripts to `scripts/`
- Include `#!/usr/bin/env bash` shebang
- Add `set -euo pipefail` for safety
- Include help text with `--help` flag

### Documentation
- Keep READMEs in each component directory
- Update root README for new features

## Code Style

- **YAML**: 2-space indentation
- **JSON**: 2-space indentation, trailing newline
- **Shell/Makefile**: Quote variables, include help comments (`## description`)
- **SQL**: Use uppercase keywords, lowercase identifiers

## Testing

```bash
make validate          # Check config files exist
make health            # Verify all services running
make check-ports       # Verify port availability
make demo              # Seed sample data
```

## Pull Request Process

1. Update documentation for any new features
2. Add entries to relevant README files
3. Test with `make install` from a clean state
4. Describe what changed and why in the PR description

## Reporting Bugs

Include:
- DIB version / commit hash
- OS and Docker version
- Output of `make status`
- Relevant logs (`make logs-postgres`, `make logs-mariadb`, etc.)
- Steps to reproduce

## License

Contributions are licensed under [Apache 2.0](LICENSE).
