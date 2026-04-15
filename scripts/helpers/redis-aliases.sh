#!/usr/bin/env bash
# ==========================================================
# DIB Redis Shell Aliases
# ==========================================================
# Usage: source scripts/helpers/redis-aliases.sh
# Add to ~/.bashrc or ~/.zshrc for persistence
# ==========================================================

# Default connection settings (override with environment variables)
REDIS_HOST="${REDIS_HOST:-localhost}"
REDIS_PORT="${REDIS_PORT:-6379}"
REDIS_PASSWORD="${REDIS_PASSWORD:-redis}"

# Base redis-cli command with auth
_redis_cmd() {
    redis-cli -h "$REDIS_HOST" -p "$REDIS_PORT" -a "$REDIS_PASSWORD" --no-auth-warning "$@"
}

# ==========================================================
# Server Information
# ==========================================================

# Show server info summary
redis-info() {
    echo "=== Redis Server Info ==="
    _redis_cmd INFO server | grep -E "^(redis_version|uptime_in|connected_clients|used_memory_human|total_system_memory_human)"
    echo ""
    echo "=== Keyspace ==="
    _redis_cmd INFO keyspace
}

# Memory usage breakdown
redis-mem() {
    echo "=== Memory Usage ==="
    _redis_cmd INFO memory | grep -E "^(used_memory_human|used_memory_peak_human|used_memory_lua|maxmemory_human|mem_fragmentation_ratio)"
    echo ""
    echo "=== Memory by Type ==="
    _redis_cmd MEMORY DOCTOR
}

# Connected clients info
redis-clients() {
    echo "=== Client Connections ==="
    _redis_cmd INFO clients
    echo ""
    echo "=== Client List ==="
    _redis_cmd CLIENT LIST
}

# ==========================================================
# Key Management
# ==========================================================

# Count keys matching a pattern
redis-keys() {
    local pattern="${1:-*}"
    echo "Counting keys matching: $pattern"
    local count
    count=$(_redis_cmd EVAL "local count = 0; local cursor = '0'; repeat local result = redis.call('SCAN', cursor, 'MATCH', ARGV[1], 'COUNT', 1000); cursor = result[1]; count = count + #result[2]; until cursor == '0'; return count" 0 "$pattern")
    echo "Total keys: $count"
}

# Find biggest keys (by memory)
redis-big() {
    local count="${1:-10}"
    echo "=== Top $count Biggest Keys ==="
    _redis_cmd --bigkeys 2>/dev/null | head -50
}

# Sample random keys
redis-sample() {
    local count="${1:-10}"
    echo "=== Random $count Keys ==="
    for _ in $(seq 1 "$count"); do
        key=$(_redis_cmd RANDOMKEY)
        if [ -n "$key" ]; then
            type=$(_redis_cmd TYPE "$key")
            ttl=$(_redis_cmd TTL "$key")
            echo "$key (type: $type, ttl: $ttl)"
        fi
    done
}

# Key TTL distribution
redis-ttl() {
    echo "=== Keys by TTL Status ==="
    echo "Persistent (no TTL):"
    _redis_cmd EVAL "local count = 0; local cursor = '0'; repeat local result = redis.call('SCAN', cursor, 'COUNT', 1000); cursor = result[1]; for i, key in ipairs(result[2]) do if redis.call('TTL', key) == -1 then count = count + 1 end end until cursor == '0'; return count" 0
    echo "With TTL:"
    _redis_cmd EVAL "local count = 0; local cursor = '0'; repeat local result = redis.call('SCAN', cursor, 'COUNT', 1000); cursor = result[1]; for i, key in ipairs(result[2]) do if redis.call('TTL', key) > 0 then count = count + 1 end end until cursor == '0'; return count" 0
}

# ==========================================================
# Performance
# ==========================================================

# Show slow log
redis-slow() {
    local count="${1:-10}"
    echo "=== Last $count Slow Commands ==="
    _redis_cmd SLOWLOG GET "$count"
}

# Show slow log length
redis-slow-count() {
    _redis_cmd SLOWLOG LEN
}

# Reset slow log
redis-slow-reset() {
    _redis_cmd SLOWLOG RESET
    echo "Slow log reset"
}

# Keyspace statistics
redis-stats() {
    echo "=== Keyspace Stats ==="
    _redis_cmd INFO stats | grep -E "^(total_connections_received|total_commands_processed|keyspace_hits|keyspace_misses|expired_keys|evicted_keys)"
    
    hits=$(_redis_cmd INFO stats | grep "keyspace_hits:" | cut -d: -f2 | tr -d '\r')
    misses=$(_redis_cmd INFO stats | grep "keyspace_misses:" | cut -d: -f2 | tr -d '\r')
    if [ "$hits" -gt 0 ] || [ "$misses" -gt 0 ]; then
        total=$((hits + misses))
        ratio=$(echo "scale=2; $hits * 100 / $total" | bc)
        echo ""
        echo "Cache hit ratio: ${ratio}%"
    fi
}

# Live command monitor (careful in production!)
redis-monitor() {
    echo "=== Live Monitor (Ctrl+C to stop) ==="
    _redis_cmd MONITOR
}

# ==========================================================
# Replication
# ==========================================================

# Show replication info
redis-replication() {
    echo "=== Replication Status ==="
    _redis_cmd INFO replication
}

# ==========================================================
# Dangerous Operations (with confirmation)
# ==========================================================

# Flush database with confirmation
redis-flush-ask() {
    echo "WARNING: This will delete ALL keys in the current database!"
    read -rp "Type 'yes' to confirm: " confirm
    if [ "$confirm" = "yes" ]; then
        _redis_cmd FLUSHDB
        echo "Database flushed"
    else
        echo "Aborted"
    fi
}

# Flush all databases with confirmation
redis-flushall-ask() {
    echo "WARNING: This will delete ALL keys in ALL databases!"
    read -rp "Type 'yes-all' to confirm: " confirm
    if [ "$confirm" = "yes-all" ]; then
        _redis_cmd FLUSHALL
        echo "All databases flushed"
    else
        echo "Aborted"
    fi
}

# ==========================================================
# Utility
# ==========================================================

# Test connection
redis-ping() {
    _redis_cmd PING
}

# Show config
redis-config() {
    local pattern="${1:-*}"
    _redis_cmd CONFIG GET "$pattern"
}

# Database size
redis-dbsize() {
    _redis_cmd DBSIZE
}

# Last save time
redis-lastsave() {
    timestamp=$(_redis_cmd LASTSAVE)
    echo "Last save: $(date -r "$timestamp" 2>/dev/null || date -d "@$timestamp")"
}

# Trigger background save
redis-bgsave() {
    _redis_cmd BGSAVE
}

# Help
redis-help() {
    echo "DIB Redis Helper Commands"
    echo "========================="
    echo ""
    echo "Server Info:"
    echo "  redis-info          - Server info summary"
    echo "  redis-mem           - Memory usage breakdown"
    echo "  redis-clients       - Connected clients"
    echo "  redis-stats         - Keyspace statistics"
    echo "  redis-replication   - Replication status"
    echo ""
    echo "Key Management:"
    echo "  redis-keys [pattern] - Count keys (default: *)"
    echo "  redis-big [n]        - Find n biggest keys (default: 10)"
    echo "  redis-sample [n]     - Show n random keys"
    echo "  redis-ttl            - TTL distribution"
    echo ""
    echo "Performance:"
    echo "  redis-slow [n]       - Show last n slow commands"
    echo "  redis-slow-count     - Count slow log entries"
    echo "  redis-slow-reset     - Reset slow log"
    echo "  redis-monitor        - Live command monitor"
    echo ""
    echo "Utility:"
    echo "  redis-ping           - Test connection"
    echo "  redis-config [pat]   - Show config matching pattern"
    echo "  redis-dbsize         - Database key count"
    echo "  redis-lastsave       - Last save timestamp"
    echo "  redis-bgsave         - Trigger background save"
    echo ""
    echo "Dangerous (with confirmation):"
    echo "  redis-flush-ask      - Flush current database"
    echo "  redis-flushall-ask   - Flush all databases"
}

# Show help on source
echo "DIB Redis helpers loaded. Type 'redis-help' for available commands."
