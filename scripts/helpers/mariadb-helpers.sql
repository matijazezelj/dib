-- ==========================================================
-- DIB MariaDB Helper Stored Procedures
-- ==========================================================
-- Usage: CALL dib_databases();
-- Install: Mount as /docker-entrypoint-initdb.d/99-helpers.sql
-- ==========================================================

DELIMITER //

-- ==========================================================
-- Database Administration
-- ==========================================================

-- List all databases with sizes
CREATE PROCEDURE IF NOT EXISTS dib_databases()
BEGIN
    SELECT 
        table_schema AS `database`,
        ROUND(SUM(data_length + index_length) / 1024 / 1024, 2) AS size_mb
    FROM information_schema.tables
    GROUP BY table_schema
    ORDER BY SUM(data_length + index_length) DESC;
END //

-- List all tables with sizes
CREATE PROCEDURE IF NOT EXISTS dib_tables()
BEGIN
    SELECT 
        table_schema AS `database`,
        table_name AS `table`,
        ROUND((data_length + index_length) / 1024 / 1024, 2) AS size_mb,
        table_rows AS rows,
        engine
    FROM information_schema.tables
    WHERE table_schema NOT IN ('mysql', 'information_schema', 'performance_schema', 'sys')
    ORDER BY (data_length + index_length) DESC
    LIMIT 20;
END //

-- List all users
CREATE PROCEDURE IF NOT EXISTS dib_users()
BEGIN
    SELECT 
        user AS username,
        host,
        IF(Super_priv = 'Y', 'YES', 'NO') AS is_super,
        IF(Grant_priv = 'Y', 'YES', 'NO') AS can_grant,
        max_connections,
        max_user_connections
    FROM mysql.user
    ORDER BY user;
END //

-- ==========================================================
-- Connection Management
-- ==========================================================

-- Show active processes
CREATE PROCEDURE IF NOT EXISTS dib_processes()
BEGIN
    SELECT 
        id AS process_id,
        user,
        host,
        db AS `database`,
        command,
        time AS seconds,
        state,
        LEFT(info, 80) AS query
    FROM information_schema.processlist
    WHERE command != 'Sleep'
    ORDER BY time DESC;
END //

-- Show all connections by user
CREATE PROCEDURE IF NOT EXISTS dib_connections()
BEGIN
    SELECT 
        user,
        host,
        db AS `database`,
        command,
        COUNT(*) AS connections
    FROM information_schema.processlist
    GROUP BY user, host, db, command
    ORDER BY connections DESC;
END //

-- Kill idle connections older than N seconds
CREATE PROCEDURE IF NOT EXISTS dib_kill_idle(IN max_idle_seconds INT)
BEGIN
    DECLARE done INT DEFAULT FALSE;
    DECLARE conn_id BIGINT;
    DECLARE cur CURSOR FOR 
        SELECT id FROM information_schema.processlist 
        WHERE command = 'Sleep' AND time > max_idle_seconds AND user != 'system user';
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;
    
    OPEN cur;
    kill_loop: LOOP
        FETCH cur INTO conn_id;
        IF done THEN
            LEAVE kill_loop;
        END IF;
        KILL conn_id;
    END LOOP;
    CLOSE cur;
    
    SELECT CONCAT('Killed idle connections older than ', max_idle_seconds, ' seconds') AS result;
END //

-- ==========================================================
-- Replication
-- ==========================================================

-- Show replica status (simplified)
CREATE PROCEDURE IF NOT EXISTS dib_replication()
BEGIN
    SHOW SLAVE STATUS\G
END //

-- Show binary log status
CREATE PROCEDURE IF NOT EXISTS dib_binlog()
BEGIN
    SHOW MASTER STATUS;
    SHOW BINARY LOGS;
END //

-- ==========================================================
-- Performance
-- ==========================================================

-- Table statistics
CREATE PROCEDURE IF NOT EXISTS dib_table_stats()
BEGIN
    SELECT 
        table_schema AS `database`,
        table_name AS `table`,
        table_rows AS rows,
        ROUND(data_length / 1024 / 1024, 2) AS data_mb,
        ROUND(index_length / 1024 / 1024, 2) AS index_mb,
        ROUND(data_free / 1024 / 1024, 2) AS fragmented_mb
    FROM information_schema.tables
    WHERE table_schema NOT IN ('mysql', 'information_schema', 'performance_schema', 'sys')
    ORDER BY (data_length + index_length) DESC
    LIMIT 20;
END //

-- Index statistics
CREATE PROCEDURE IF NOT EXISTS dib_index_stats()
BEGIN
    SELECT 
        table_schema AS `database`,
        table_name AS `table`,
        index_name,
        column_name,
        cardinality,
        nullable
    FROM information_schema.statistics
    WHERE table_schema NOT IN ('mysql', 'information_schema', 'performance_schema', 'sys')
    ORDER BY table_schema, table_name, seq_in_index;
END //

-- Unused indexes (requires performance_schema)
CREATE PROCEDURE IF NOT EXISTS dib_unused_indexes()
BEGIN
    SELECT 
        object_schema AS `database`,
        object_name AS `table`,
        index_name
    FROM performance_schema.table_io_waits_summary_by_index_usage
    WHERE index_name IS NOT NULL
      AND count_star = 0
      AND object_schema NOT IN ('mysql', 'performance_schema')
    ORDER BY object_schema, object_name;
END //

-- InnoDB engine status summary
CREATE PROCEDURE IF NOT EXISTS dib_engine_status()
BEGIN
    SELECT 
        'Buffer Pool' AS metric,
        CONCAT(ROUND(@@innodb_buffer_pool_size / 1024 / 1024, 0), ' MB') AS value
    UNION ALL
    SELECT 
        'Log File Size',
        CONCAT(ROUND(@@innodb_log_file_size / 1024 / 1024, 0), ' MB')
    UNION ALL
    SELECT 
        'Flush Method',
        @@innodb_flush_method
    UNION ALL
    SELECT 
        'Buffer Pool Instances',
        @@innodb_buffer_pool_instances;
END //

-- ==========================================================
-- Variables and Status
-- ==========================================================

-- Search variables by pattern
CREATE PROCEDURE IF NOT EXISTS dib_variables(IN pattern VARCHAR(100))
BEGIN
    SET @sql = CONCAT('SHOW VARIABLES LIKE "', pattern, '"');
    PREPARE stmt FROM @sql;
    EXECUTE stmt;
    DEALLOCATE PREPARE stmt;
END //

-- Search status by pattern
CREATE PROCEDURE IF NOT EXISTS dib_status(IN pattern VARCHAR(100))
BEGIN
    SET @sql = CONCAT('SHOW GLOBAL STATUS LIKE "', pattern, '"');
    PREPARE stmt FROM @sql;
    EXECUTE stmt;
    DEALLOCATE PREPARE stmt;
END //

-- ==========================================================
-- Locks
-- ==========================================================

-- Show current locks
CREATE PROCEDURE IF NOT EXISTS dib_locks()
BEGIN
    SELECT 
        r.trx_id AS waiting_trx,
        r.trx_mysql_thread_id AS waiting_thread,
        r.trx_query AS waiting_query,
        b.trx_id AS blocking_trx,
        b.trx_mysql_thread_id AS blocking_thread,
        b.trx_query AS blocking_query
    FROM information_schema.innodb_lock_waits w
    JOIN information_schema.innodb_trx b ON b.trx_id = w.blocking_trx_id
    JOIN information_schema.innodb_trx r ON r.trx_id = w.requesting_trx_id;
END //

-- ==========================================================
-- Help
-- ==========================================================

CREATE PROCEDURE IF NOT EXISTS dib_help()
BEGIN
    SELECT 'DIB MariaDB Helper Procedures' AS title;
    SELECT 'CALL dib_databases()' AS command, 'List databases with sizes' AS description
    UNION ALL SELECT 'CALL dib_tables()', 'List tables with sizes'
    UNION ALL SELECT 'CALL dib_users()', 'List users'
    UNION ALL SELECT 'CALL dib_processes()', 'Show active processes'
    UNION ALL SELECT 'CALL dib_connections()', 'Show connections summary'
    UNION ALL SELECT 'CALL dib_kill_idle(300)', 'Kill idle connections >N sec'
    UNION ALL SELECT 'CALL dib_replication()', 'Show replica status'
    UNION ALL SELECT 'CALL dib_binlog()', 'Show binary log status'
    UNION ALL SELECT 'CALL dib_table_stats()', 'Table statistics'
    UNION ALL SELECT 'CALL dib_index_stats()', 'Index statistics'
    UNION ALL SELECT 'CALL dib_engine_status()', 'InnoDB engine summary'
    UNION ALL SELECT 'CALL dib_variables("%pattern%")', 'Search variables'
    UNION ALL SELECT 'CALL dib_status("%pattern%")', 'Search status'
    UNION ALL SELECT 'CALL dib_locks()', 'Show waiting locks';
END //

DELIMITER ;

-- Show help on load
SELECT 'DIB MariaDB Helpers loaded. Type: CALL dib_help();' AS message;
