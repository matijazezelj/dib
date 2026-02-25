# Security Policy

## Supported Versions

| Version | Supported |
|---------|-----------|
| 0.x     | Yes       |

## Reporting a Vulnerability

If you discover a security vulnerability, please report it responsibly:

1. **Do NOT** open a public GitHub issue
2. Email security details to the maintainers
3. Include steps to reproduce, impact assessment, and suggested fix if possible
4. You will receive a response within 48 hours

## Security Considerations

### Default Credentials

DIB ships with default development credentials in `.env.example`. **Change all passwords before any non-local deployment.** The `make install` command auto-generates a Grafana password, but database passwords use defaults.

For production-like setups:
```bash
# Generate strong passwords for all databases
make generate-passwords
```

### Network Exposure

By default:
- **All databases**: Bound to `127.0.0.1` (local only)
- **All WebUIs**: Bound to `0.0.0.0` (accessible externally, password-protected)
- **Grafana**: Bound to `0.0.0.0` (password-protected, auto-generated on install)
- **Prometheus**: Bound to `127.0.0.1` (local only)

### Container Security

All database containers are hardened:
- `read_only: true` filesystem where possible
- `cap_drop: [ALL]` — drop all Linux capabilities
- `security_opt: [no-new-privileges:true]` — prevent privilege escalation
- `tmpfs` mounts for runtime directories
- `restart: unless-stopped` — auto-recovery

### Data Privacy

- Database contents are stored in Docker volumes on the host
- Backups are written to the local `backups/` directory
- No data is transmitted externally
- Prometheus metrics contain performance data only, no query content

## Security Best Practices

1. **Change default passwords**: Update all credentials in `.env` for non-local use
2. **Restrict network binding**: Keep databases bound to `127.0.0.1`
3. **Rotate Grafana password**: Auto-generated on install, rotate periodically
4. **Update container images**: Pull latest images periodically
5. **Review backup permissions**: Ensure `backups/` directory has appropriate access
6. **Use TLS**: For remote access, put a reverse proxy with TLS in front of WebUIs
7. **Monitor access**: Check Grafana dashboards for unusual connection patterns

## Known Limitations

- Default credentials are insecure — intended for local development only
- No TLS between containers (internal Docker network is trusted)
- CloudBeaver initial setup wizard requires manual completion
- Backup scripts store credentials in environment variables
