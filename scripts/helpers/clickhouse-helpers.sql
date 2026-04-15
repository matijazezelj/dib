-- ==========================================================
-- DIB ClickHouse Helper Views and Queries
-- ==========================================================
-- Usage: clickhouse-client < scripts/helpers/clickhouse-helpers.sql
-- Or run individual queries as needed
-- ==========================================================

-- Create a helper database
CREATE DATABASE IF NOT EXISTS dib;

-- ==========================================================
-- Database & Table Information
-- ==========================================================

-- View: Database sizes
CREATE OR REPLACE VIEW dib.databases AS
SELECT 
    database,
    formatReadableSize(sum(bytes_on_disk)) AS size,
    sum(rows) AS total_rows,
    count() AS tables
FROM system.parts
WHERE active
GROUP BY database
ORDER BY sum(bytes_on_disk) DESC;

-- View: Table sizes
CREATE OR REPLACE VIEW dib.tables AS
SELECT 
    database,
    table,
    formatReadableSize(sum(bytes_on_disk)) AS size,
    formatReadableSize(sum(data_uncompressed_bytes)) AS uncompressed,
    sum(rows) AS rows,
    count() AS parts,
    round(sum(data_compressed_bytes) / sum(data_uncompressed_bytes), 2) AS compression_ratio
FROM system.parts
WHERE active
GROUP BY database, table
ORDER BY sum(bytes_on_disk) DESC
LIMIT 50;

-- View: Column sizes for a table (use with: SELECT * FROM dib.columns WHERE table = 'your_table')
CREATE OR REPLACE VIEW dib.columns AS
SELECT 
    database,
    table,
    column,
    type,
    formatReadableSize(sum(column_data_compressed_bytes)) AS compressed,
    formatReadableSize(sum(column_data_uncompressed_bytes)) AS uncompressed,
    round(sum(column_data_compressed_bytes) / sum(column_data_uncompressed_bytes), 2) AS ratio
FROM system.parts_columns
WHERE active
GROUP BY database, table, column, type
ORDER BY sum(column_data_compressed_bytes) DESC;

-- ==========================================================
-- Query Performance
-- ==========================================================

-- View: Running queries
CREATE OR REPLACE VIEW dib.processes AS
SELECT 
    query_id,
    user,
    elapsed,
    formatReadableSize(read_bytes) AS read,
    read_rows,
    formatReadableSize(memory_usage) AS memory,
    substring(query, 1, 100) AS query_preview
FROM system.processes
WHERE is_cancelled = 0 AND query_id != ''
ORDER BY elapsed DESC;

-- View: Recent slow queries (>1 second)
CREATE OR REPLACE VIEW dib.slow_queries AS
SELECT 
    query_start_time,
    query_duration_ms / 1000 AS duration_sec,
    user,
    formatReadableSize(read_bytes) AS read,
    read_rows,
    formatReadableSize(memory_usage) AS memory,
    substring(query, 1, 150) AS query_preview
FROM system.query_log
WHERE type = 'QueryFinish' 
    AND query_duration_ms > 1000
    AND query_start_time > now() - INTERVAL 1 DAY
ORDER BY query_start_time DESC
LIMIT 100;

-- View: Query types summary
CREATE OR REPLACE VIEW dib.query_stats AS
SELECT 
    type,
    count() AS count,
    round(avg(query_duration_ms)) AS avg_duration_ms,
    round(max(query_duration_ms)) AS max_duration_ms,
    formatReadableSize(sum(read_bytes)) AS total_read,
    sum(read_rows) AS total_rows_read
FROM system.query_log
WHERE query_start_time > now() - INTERVAL 1 DAY
GROUP BY type
ORDER BY count DESC;

-- ==========================================================
-- Replication & Cluster
-- ==========================================================

-- View: Replication status
CREATE OR REPLACE VIEW dib.replication AS
SELECT 
    database,
    table,
    replica_name,
    is_leader,
    total_replicas,
    active_replicas,
    queue_size,
    inserts_in_queue,
    merges_in_queue,
    log_pointer,
    absolute_delay
FROM system.replicas
ORDER BY database, table;

-- View: Cluster info (if configured)
CREATE OR REPLACE VIEW dib.clusters AS
SELECT 
    cluster,
    host_name,
    host_address,
    port,
    is_local,
    errors_count
FROM system.clusters
ORDER BY cluster, host_name;

-- ==========================================================
-- Merges & Background Operations
-- ==========================================================

-- View: Current merges
CREATE OR REPLACE VIEW dib.merges AS
SELECT 
    database,
    table,
    round(elapsed, 1) AS elapsed_sec,
    round(progress * 100, 1) AS progress_pct,
    formatReadableSize(bytes_read_uncompressed) AS bytes_read,
    formatReadableSize(bytes_written_uncompressed) AS bytes_written,
    rows_read,
    rows_written
FROM system.merges
ORDER BY elapsed DESC;

-- View: Mutations in progress
CREATE OR REPLACE VIEW dib.mutations AS
SELECT 
    database,
    table,
    mutation_id,
    command,
    create_time,
    is_done,
    parts_to_do,
    latest_fail_reason
FROM system.mutations
WHERE NOT is_done
ORDER BY create_time DESC;

-- ==========================================================
-- Disk & Storage
-- ==========================================================

-- View: Disk usage
CREATE OR REPLACE VIEW dib.disks AS
SELECT 
    name,
    path,
    formatReadableSize(free_space) AS free,
    formatReadableSize(total_space) AS total,
    round((total_space - free_space) / total_space * 100, 1) AS used_pct
FROM system.disks;

-- View: Parts by partition
CREATE OR REPLACE VIEW dib.partitions AS
SELECT 
    database,
    table,
    partition,
    count() AS parts,
    sum(rows) AS rows,
    formatReadableSize(sum(bytes_on_disk)) AS size,
    min(min_date) AS min_date,
    max(max_date) AS max_date
FROM system.parts
WHERE active
GROUP BY database, table, partition
ORDER BY database, table, partition;

-- ==========================================================
-- Settings
-- ==========================================================

-- View: Changed settings
CREATE OR REPLACE VIEW dib.settings_changed AS
SELECT 
    name,
    value,
    description
FROM system.settings
WHERE changed = 1
ORDER BY name;

-- View: Memory settings
CREATE OR REPLACE VIEW dib.settings_memory AS
SELECT 
    name,
    value,
    description
FROM system.settings
WHERE name LIKE '%memory%' OR name LIKE '%buffer%'
ORDER BY name;

-- ==========================================================
-- Utility Functions (as queries)
-- ==========================================================

-- Show help (list available views)
SELECT '=== DIB ClickHouse Helper Views ===' AS message;
SELECT name AS view, 'SELECT * FROM dib.' || name AS query
FROM system.tables 
WHERE database = 'dib' AND engine = 'View'
ORDER BY name;

-- Example usage printed
SELECT '';
SELECT '=== Example Usage ===' AS message;
SELECT 'SELECT * FROM dib.databases' AS example UNION ALL
SELECT 'SELECT * FROM dib.tables' UNION ALL
SELECT 'SELECT * FROM dib.slow_queries' UNION ALL
SELECT 'SELECT * FROM dib.processes' UNION ALL
SELECT 'SELECT * FROM dib.disks' UNION ALL
SELECT 'SELECT * FROM dib.settings_changed';
