-- =============================================================
--  procedures.sql  |  ecommerce_db
--  Dynamic SQL execution engine
-- =============================================================

USE ecommerce_db;

DELIMITER $$

-- -----------------------------------------------------------
-- HELPER: validate_table
--   Returns 1 if table exists in current DB, 0 otherwise.
--   Prevents SQL injection via table name.
-- -----------------------------------------------------------
DROP FUNCTION IF EXISTS validate_table $$
CREATE FUNCTION validate_table(p_table VARCHAR(128))
RETURNS TINYINT
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE v_count TINYINT DEFAULT 0;
    SELECT COUNT(*) INTO v_count
    FROM   INFORMATION_SCHEMA.TABLES
    WHERE  TABLE_SCHEMA = DATABASE()
      AND  TABLE_NAME   = p_table
      AND  TABLE_TYPE   = 'BASE TABLE';
    RETURN v_count;
END $$

-- -----------------------------------------------------------
-- HELPER: validate_column
--   Returns 1 if column exists in given table.
-- -----------------------------------------------------------
DROP FUNCTION IF EXISTS validate_column $$
CREATE FUNCTION validate_column(p_table VARCHAR(128), p_col VARCHAR(128))
RETURNS TINYINT
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE v_count TINYINT DEFAULT 0;
    SELECT COUNT(*) INTO v_count
    FROM   INFORMATION_SCHEMA.COLUMNS
    WHERE  TABLE_SCHEMA = DATABASE()
      AND  TABLE_NAME   = p_table
      AND  COLUMN_NAME  = p_col;
    RETURN v_count;
END $$

-- -----------------------------------------------------------
-- HELPER: is_numeric_column
--   Returns 1 if column data type is numeric (for aggregations).
-- -----------------------------------------------------------
DROP FUNCTION IF EXISTS is_numeric_column $$
CREATE FUNCTION is_numeric_column(p_table VARCHAR(128), p_col VARCHAR(128))
RETURNS TINYINT
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE v_count TINYINT DEFAULT 0;
    SELECT COUNT(*) INTO v_count
    FROM   INFORMATION_SCHEMA.COLUMNS
    WHERE  TABLE_SCHEMA = DATABASE()
      AND  TABLE_NAME   = p_table
      AND  COLUMN_NAME  = p_col
      AND  DATA_TYPE IN (
              'tinyint','smallint','mediumint','int','bigint',
              'decimal','numeric','float','double','real');
    RETURN v_count;
END $$

-- -----------------------------------------------------------
-- PROC: handle_aggregate
--   Executes AVG / SUM / COUNT / MIN / MAX and stores result.
-- -----------------------------------------------------------
DROP PROCEDURE IF EXISTS handle_aggregate $$
CREATE PROCEDURE handle_aggregate(
    IN  p_op_id     INT,
    IN  p_table     VARCHAR(128),
    IN  p_column    VARCHAR(128),
    IN  p_op_name   VARCHAR(50),
    IN  p_condition VARCHAR(1000),
    OUT p_result    TEXT,
    OUT p_error     TEXT
)
BEGIN
    DECLARE v_sql       TEXT;
    DECLARE v_where     TEXT DEFAULT '';
    DECLARE v_start_ms  BIGINT;
    DECLARE v_exec_ms   INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
            p_error = MESSAGE_TEXT;
        SET p_result = NULL;
    END;

    -- Validate operation name
    IF p_op_name NOT IN ('AVG','SUM','COUNT','MIN','MAX') THEN
        SET p_error = CONCAT('Unsupported aggregate: ', p_op_name);
        LEAVE proc_label;  -- will jump to end
    END IF;

    -- Validate table
    IF validate_table(p_table) = 0 THEN
        SET p_error = CONCAT('Table not found: ', p_table);
        LEAVE proc_label;
    END IF;

    -- Validate column (COUNT(*) exempted)
    IF p_op_name != 'COUNT' AND validate_column(p_table, p_column) = 0 THEN
        SET p_error = CONCAT('Column not found: ', p_column, ' in ', p_table);
        LEAVE proc_label;
    END IF;

    -- Numeric check (AVG, SUM, MIN, MAX require numeric)
    IF p_op_name IN ('AVG','SUM','MIN','MAX')
       AND is_numeric_column(p_table, p_column) = 0 THEN
        SET p_error = CONCAT('Column ', p_column, ' is not numeric');
        LEAVE proc_label;
    END IF;

    IF p_condition IS NOT NULL AND TRIM(p_condition) != '' THEN
        SET v_where = CONCAT(' WHERE ', p_condition);
    END IF;

    IF p_op_name = 'COUNT' THEN
        SET v_sql = CONCAT('SELECT ', p_op_name, '(*) INTO @agg_result FROM `',
                            p_table, '`', v_where);
    ELSE
        SET v_sql = CONCAT('SELECT ', p_op_name, '(`', p_column, '`) INTO @agg_result FROM `',
                            p_table, '`', v_where);
    END IF;

    SET v_start_ms = UNIX_TIMESTAMP(NOW(3)) * 1000;
    PREPARE stmt FROM v_sql;
    EXECUTE stmt;
    DEALLOCATE PREPARE stmt;
    SET v_exec_ms = CAST((UNIX_TIMESTAMP(NOW(3)) * 1000 - v_start_ms) AS INT);

    SET p_result = CAST(@agg_result AS CHAR);

    INSERT INTO execution_log (operation_id, executed_sql, result_value, status, executed_at, execution_ms)
    VALUES (p_op_id, v_sql, p_result, 'SUCCESS', NOW(), v_exec_ms);

    proc_label: BEGIN END;
END $$

-- -----------------------------------------------------------
-- PROC: handle_arithmetic
--   col = col {+|-|*|/} value  (mass UPDATE)
-- -----------------------------------------------------------
DROP PROCEDURE IF EXISTS handle_arithmetic $$
CREATE PROCEDURE handle_arithmetic(
    IN  p_op_id     INT,
    IN  p_table     VARCHAR(128),
    IN  p_col       VARCHAR(128),
    IN  p_src_col   VARCHAR(128),
    IN  p_op_name   VARCHAR(50),
    IN  p_value     VARCHAR(500),
    IN  p_condition VARCHAR(1000),
    OUT p_result    TEXT,
    OUT p_error     TEXT
)
BEGIN
    DECLARE v_sql      TEXT;
    DECLARE v_op_sym   CHAR(1);
    DECLARE v_where    TEXT DEFAULT '';
    DECLARE v_start_ms BIGINT;
    DECLARE v_exec_ms  INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 p_error = MESSAGE_TEXT;
        SET p_result = NULL;
    END;

    -- Map name to operator symbol
    CASE p_op_name
        WHEN 'ADD'      THEN SET v_op_sym = '+';
        WHEN 'SUBTRACT' THEN SET v_op_sym = '-';
        WHEN 'MULTIPLY' THEN SET v_op_sym = '*';
        WHEN 'DIVIDE'   THEN SET v_op_sym = '/';
        ELSE
            SET p_error = CONCAT('Unsupported arithmetic op: ', p_op_name);
            LEAVE proc_label;
    END CASE;

    IF validate_table(p_table)         = 0 THEN SET p_error = CONCAT('Table not found: ', p_table);      LEAVE proc_label; END IF;
    IF validate_column(p_table, p_col) = 0 THEN SET p_error = CONCAT('Column not found: ', p_col);       LEAVE proc_label; END IF;
    IF is_numeric_column(p_table, p_col) = 0 THEN SET p_error = CONCAT('Non-numeric column: ', p_col);   LEAVE proc_label; END IF;

    -- Guard: no divide by zero
    IF p_op_name = 'DIVIDE' AND (p_value IS NULL OR CAST(p_value AS DECIMAL(30,10)) = 0) THEN
        SET p_error = 'DIVIDE by zero rejected';
        LEAVE proc_label;
    END IF;

    IF p_condition IS NOT NULL AND TRIM(p_condition) != '' THEN
        SET v_where = CONCAT(' WHERE ', p_condition);
    END IF;

    SET v_sql = CONCAT(
        'UPDATE `', p_table, '` SET `', p_col, '` = `', p_src_col, '` ',
        v_op_sym, ' ', p_value, v_where
    );

    SET v_start_ms = UNIX_TIMESTAMP(NOW(3)) * 1000;
    PREPARE stmt FROM v_sql;
    EXECUTE stmt;
    DEALLOCATE PREPARE stmt;
    SET v_exec_ms = CAST((UNIX_TIMESTAMP(NOW(3)) * 1000 - v_start_ms) AS INT);

    SET p_result = CONCAT('Rows affected: ', ROW_COUNT());
    INSERT INTO execution_log (operation_id, executed_sql, result_value, status, executed_at, execution_ms)
    VALUES (p_op_id, v_sql, p_result, 'SUCCESS', NOW(), v_exec_ms);

    proc_label: BEGIN END;
END $$

-- -----------------------------------------------------------
-- PROC: handle_update
--   Generic UPDATE: SET clause comes from op_value field.
-- -----------------------------------------------------------
DROP PROCEDURE IF EXISTS handle_update $$
CREATE PROCEDURE handle_update(
    IN  p_op_id     INT,
    IN  p_table     VARCHAR(128),
    IN  p_set_expr  VARCHAR(500),
    IN  p_condition VARCHAR(1000),
    OUT p_result    TEXT,
    OUT p_error     TEXT
)
BEGIN
    DECLARE v_sql      TEXT;
    DECLARE v_where    TEXT DEFAULT '';
    DECLARE v_start_ms BIGINT;
    DECLARE v_exec_ms  INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 p_error = MESSAGE_TEXT;
        SET p_result = NULL;
    END;

    IF validate_table(p_table) = 0 THEN
        SET p_error = CONCAT('Table not found: ', p_table);
        LEAVE proc_label;
    END IF;

    IF p_set_expr IS NULL OR TRIM(p_set_expr) = '' THEN
        SET p_error = 'SET clause (op_value) cannot be empty for UPDATE';
        LEAVE proc_label;
    END IF;

    IF p_condition IS NOT NULL AND TRIM(p_condition) != '' THEN
        SET v_where = CONCAT(' WHERE ', p_condition);
    END IF;

    SET v_sql = CONCAT('UPDATE `', p_table, '` SET ', p_set_expr, v_where);

    SET v_start_ms = UNIX_TIMESTAMP(NOW(3)) * 1000;
    PREPARE stmt FROM v_sql;
    EXECUTE stmt;
    DEALLOCATE PREPARE stmt;
    SET v_exec_ms = CAST((UNIX_TIMESTAMP(NOW(3)) * 1000 - v_start_ms) AS INT);

    SET p_result = CONCAT('Rows affected: ', ROW_COUNT());
    INSERT INTO execution_log (operation_id, executed_sql, result_value, status, executed_at, execution_ms)
    VALUES (p_op_id, v_sql, p_result, 'SUCCESS', NOW(), v_exec_ms);

    proc_label: BEGIN END;
END $$

-- -----------------------------------------------------------
-- PROC: handle_delete
--   Safety: rejects DELETE without a WHERE clause.
-- -----------------------------------------------------------
DROP PROCEDURE IF EXISTS handle_delete $$
CREATE PROCEDURE handle_delete(
    IN  p_op_id     INT,
    IN  p_table     VARCHAR(128),
    IN  p_condition VARCHAR(1000),
    OUT p_result    TEXT,
    OUT p_error     TEXT
)
BEGIN
    DECLARE v_sql      TEXT;
    DECLARE v_start_ms BIGINT;
    DECLARE v_exec_ms  INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 p_error = MESSAGE_TEXT;
        SET p_result = NULL;
    END;

    IF validate_table(p_table) = 0 THEN
        SET p_error = CONCAT('Table not found: ', p_table);
        LEAVE proc_label;
    END IF;

    -- Hard safety: no WHERE → reject
    IF p_condition IS NULL OR TRIM(p_condition) = '' THEN
        SET p_error = 'DELETE without WHERE clause is forbidden for safety.';
        LEAVE proc_label;
    END IF;

    SET v_sql = CONCAT('DELETE FROM `', p_table, '` WHERE ', p_condition);

    SET v_start_ms = UNIX_TIMESTAMP(NOW(3)) * 1000;
    PREPARE stmt FROM v_sql;
    EXECUTE stmt;
    DEALLOCATE PREPARE stmt;
    SET v_exec_ms = CAST((UNIX_TIMESTAMP(NOW(3)) * 1000 - v_start_ms) AS INT);

    SET p_result = CONCAT('Rows deleted: ', ROW_COUNT());
    INSERT INTO execution_log (operation_id, executed_sql, result_value, status, executed_at, execution_ms)
    VALUES (p_op_id, v_sql, p_result, 'SUCCESS', NOW(), v_exec_ms);

    proc_label: BEGIN END;
END $$

-- -----------------------------------------------------------
-- PROC: handle_insert
--   INSERT INTO table VALUES (...)
--   op_value must contain the full VALUES tuple.
-- -----------------------------------------------------------
DROP PROCEDURE IF EXISTS handle_insert $$
CREATE PROCEDURE handle_insert(
    IN  p_op_id   INT,
    IN  p_table   VARCHAR(128),
    IN  p_values  VARCHAR(500),
    OUT p_result  TEXT,
    OUT p_error   TEXT
)
BEGIN
    DECLARE v_sql      TEXT;
    DECLARE v_start_ms BIGINT;
    DECLARE v_exec_ms  INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 p_error = MESSAGE_TEXT;
        SET p_result = NULL;
    END;

    IF validate_table(p_table) = 0 THEN
        SET p_error = CONCAT('Table not found: ', p_table);
        LEAVE proc_label;
    END IF;

    IF p_values IS NULL OR TRIM(p_values) = '' THEN
        SET p_error = 'op_value (VALUES tuple) cannot be empty for INSERT';
        LEAVE proc_label;
    END IF;

    SET v_sql = CONCAT('INSERT INTO `', p_table, '` VALUES ', p_values);

    SET v_start_ms = UNIX_TIMESTAMP(NOW(3)) * 1000;
    PREPARE stmt FROM v_sql;
    EXECUTE stmt;
    DEALLOCATE PREPARE stmt;
    SET v_exec_ms = CAST((UNIX_TIMESTAMP(NOW(3)) * 1000 - v_start_ms) AS INT);

    SET p_result = CONCAT('Inserted. New ID: ', LAST_INSERT_ID());
    INSERT INTO execution_log (operation_id, executed_sql, result_value, status, executed_at, execution_ms)
    VALUES (p_op_id, v_sql, p_result, 'SUCCESS', NOW(), v_exec_ms);

    proc_label: BEGIN END;
END $$

-- -----------------------------------------------------------
-- PROC: handle_alter
--   Supports ADD_COLUMN only (safe subset of ALTER).
-- -----------------------------------------------------------
DROP PROCEDURE IF EXISTS handle_alter $$
CREATE PROCEDURE handle_alter(
    IN  p_op_id    INT,
    IN  p_table    VARCHAR(128),
    IN  p_op_name  VARCHAR(50),
    IN  p_col_def  VARCHAR(500),
    OUT p_result   TEXT,
    OUT p_error    TEXT
)
BEGIN
    DECLARE v_sql      TEXT;
    DECLARE v_start_ms BIGINT;
    DECLARE v_exec_ms  INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 p_error = MESSAGE_TEXT;
        SET p_result = NULL;
    END;

    IF validate_table(p_table) = 0 THEN
        SET p_error = CONCAT('Table not found: ', p_table);
        LEAVE proc_label;
    END IF;

    IF p_op_name NOT IN ('ADD_COLUMN') THEN
        SET p_error = CONCAT('Unsupported ALTER operation: ', p_op_name);
        LEAVE proc_label;
    END IF;

    IF p_col_def IS NULL OR TRIM(p_col_def) = '' THEN
        SET p_error = 'Column definition (op_value) cannot be empty for ALTER ADD_COLUMN';
        LEAVE proc_label;
    END IF;

    SET v_sql = CONCAT('ALTER TABLE `', p_table, '` ADD COLUMN ', p_col_def);

    SET v_start_ms = UNIX_TIMESTAMP(NOW(3)) * 1000;
    PREPARE stmt FROM v_sql;
    EXECUTE stmt;
    DEALLOCATE PREPARE stmt;
    SET v_exec_ms = CAST((UNIX_TIMESTAMP(NOW(3)) * 1000 - v_start_ms) AS INT);

    SET p_result = 'ALTER executed successfully';
    INSERT INTO execution_log (operation_id, executed_sql, result_value, status, executed_at, execution_ms)
    VALUES (p_op_id, v_sql, p_result, 'SUCCESS', NOW(), v_exec_ms);

    proc_label: BEGIN END;
END $$

-- -----------------------------------------------------------
-- MAIN PROC: process_operations
--   Reads all PENDING operations → dispatches to sub-procs.
-- -----------------------------------------------------------
DROP PROCEDURE IF EXISTS process_operations $$
CREATE PROCEDURE process_operations()
BEGIN
    -- Cursor fields
    DECLARE v_op_id     INT;
    DECLARE v_op_type   VARCHAR(50);
    DECLARE v_op_name   VARCHAR(50);
    DECLARE v_table     VARCHAR(128);
    DECLARE v_col       VARCHAR(128);
    DECLARE v_src_col   VARCHAR(128);
    DECLARE v_value     VARCHAR(500);
    DECLARE v_condition VARCHAR(1000);
    DECLARE v_done      TINYINT DEFAULT 0;

    -- Output vars
    DECLARE v_result    TEXT;
    DECLARE v_error     TEXT;
    DECLARE v_start_ms  BIGINT;
    DECLARE v_exec_ms   INT;

    -- Summary counters
    DECLARE v_total     INT DEFAULT 0;
    DECLARE v_success   INT DEFAULT 0;
    DECLARE v_failed    INT DEFAULT 0;

    DECLARE cur CURSOR FOR
        SELECT  operation_id, operation_type, operation_name,
                target_table, target_column, source_column,
                op_value, condition_clause
        FROM    operations
        WHERE   status = 'PENDING'
        ORDER BY operation_id;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    OPEN cur;

    read_loop: LOOP
        FETCH cur INTO
            v_op_id, v_op_type, v_op_name,
            v_table, v_col, v_src_col,
            v_value, v_condition;

        IF v_done THEN
            LEAVE read_loop;
        END IF;

        SET v_total   = v_total + 1;
        SET v_result  = NULL;
        SET v_error   = NULL;
        SET v_start_ms = UNIX_TIMESTAMP(NOW(3)) * 1000;

        -- Mark as RUNNING
        UPDATE operations
        SET    status = 'RUNNING'
        WHERE  operation_id = v_op_id;

        -- Dispatch based on operation_type
        CASE v_op_type

            WHEN 'AGGREGATE' THEN
                CALL handle_aggregate(v_op_id, v_table, v_col, v_op_name,
                                      v_condition, v_result, v_error);

            WHEN 'ARITHMETIC' THEN
                CALL handle_arithmetic(v_op_id, v_table, v_col, v_src_col,
                                       v_op_name, v_value, v_condition,
                                       v_result, v_error);

            WHEN 'UPDATE' THEN
                CALL handle_update(v_op_id, v_table, v_value, v_condition,
                                   v_result, v_error);

            WHEN 'DELETE' THEN
                CALL handle_delete(v_op_id, v_table, v_condition,
                                   v_result, v_error);

            WHEN 'INSERT' THEN
                CALL handle_insert(v_op_id, v_table, v_value,
                                   v_result, v_error);

            WHEN 'ALTER' THEN
                CALL handle_alter(v_op_id, v_table, v_op_name, v_value,
                                  v_result, v_error);

            ELSE
                SET v_error = CONCAT('Unknown operation_type: ', v_op_type);
        END CASE;

        SET v_exec_ms = CAST((UNIX_TIMESTAMP(NOW(3)) * 1000 - v_start_ms) AS INT);

        IF v_error IS NULL THEN
            UPDATE operations
            SET    status        = 'DONE',
                   result_value  = v_result,
                   error_message = NULL,
                   executed_at   = NOW(),
                   execution_ms  = v_exec_ms
            WHERE  operation_id  = v_op_id;
            SET v_success = v_success + 1;
        ELSE
            UPDATE operations
            SET    status        = 'ERROR',
                   result_value  = NULL,
                   error_message = v_error,
                   executed_at   = NOW(),
                   execution_ms  = v_exec_ms
            WHERE  operation_id  = v_op_id;

            -- Also write error to execution_log
            INSERT INTO execution_log
                (operation_id, executed_sql, result_value, status, error_message, executed_at, execution_ms)
            VALUES
                (v_op_id, CONCAT('OP_TYPE=',v_op_type,' TABLE=',v_table),
                 NULL, 'ERROR', v_error, NOW(), v_exec_ms);

            SET v_failed = v_failed + 1;
        END IF;

    END LOOP;

    CLOSE cur;

    -- Print execution summary
    SELECT  v_total   AS total_processed,
            v_success AS successful,
            v_failed  AS failed,
            NOW()     AS completed_at;
END $$

-- -----------------------------------------------------------
-- UTILITY: reset_operations
--   Resets all DONE/ERROR operations back to PENDING
--   Useful for re-running demos.
-- -----------------------------------------------------------
DROP PROCEDURE IF EXISTS reset_operations $$
CREATE PROCEDURE reset_operations()
BEGIN
    UPDATE operations
    SET    status        = 'PENDING',
           result_value  = NULL,
           error_message = NULL,
           executed_at   = NULL,
           execution_ms  = NULL
    WHERE  status IN ('DONE', 'ERROR');

    TRUNCATE TABLE execution_log;

    SELECT ROW_COUNT() AS operations_reset;
END $$

-- -----------------------------------------------------------
-- UTILITY: show_results
--   Quick overview of all operations and their outcomes.
-- -----------------------------------------------------------
DROP PROCEDURE IF EXISTS show_results $$
CREATE PROCEDURE show_results()
BEGIN
    SELECT
        operation_id,
        operation_type,
        operation_name,
        target_table,
        target_column,
        status,
        result_value,
        error_message,
        execution_ms,
        executed_at
    FROM  operations
    ORDER BY operation_id;
END $$

DELIMITER ;
