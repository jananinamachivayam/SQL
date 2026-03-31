-- =============================================================
--  init.sql  |  ecommerce_db
--  Master initialisation file — loaded automatically by Docker
--  via /docker-entrypoint-initdb.d/
--
--  Execution order:
--    1. schema.sql      – database objects (tables, indexes)
--    2. procedures.sql  – stored procedures & helper functions
--    3. sample_data.sql – seed data + example operations
-- =============================================================

-- Ensure we are in the right database
CREATE DATABASE IF NOT EXISTS ecommerce_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE ecommerce_db;

-- Allow stored routines with security context
SET GLOBAL log_bin_trust_function_creators = 1;
SET SESSION sql_mode = 'STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';

-- ── 1. Schema ──────────────────────────────────────────────
-- -----------------------------------------------------------
-- TABLES
-- -----------------------------------------------------------

CREATE TABLE IF NOT EXISTS departments (
    department_id   INT           NOT NULL AUTO_INCREMENT,
    department_name VARCHAR(100)  NOT NULL,
    budget          DECIMAL(15,2) NOT NULL DEFAULT 0.00,
    location        VARCHAR(100),
    created_at      DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (department_id),
    UNIQUE KEY uq_dept_name (department_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS employees (
    employee_id   INT            NOT NULL AUTO_INCREMENT,
    full_name     VARCHAR(150)   NOT NULL,
    email         VARCHAR(200)   NOT NULL,
    department    VARCHAR(100)   NOT NULL,
    job_title     VARCHAR(100),
    salary        DECIMAL(12,2)  NOT NULL DEFAULT 0.00,
    hire_date     DATE           NOT NULL,
    is_active     TINYINT(1)     NOT NULL DEFAULT 1,
    created_at    DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at    DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (employee_id),
    UNIQUE KEY uq_emp_email (email),
    INDEX idx_emp_dept   (department),
    INDEX idx_emp_active (is_active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS users (
    user_id       INT            NOT NULL AUTO_INCREMENT,
    full_name     VARCHAR(150)   NOT NULL,
    email         VARCHAR(200)   NOT NULL,
    country       VARCHAR(80)    NOT NULL DEFAULT 'US',
    total_spent   DECIMAL(12,2)  NOT NULL DEFAULT 0.00,
    loyalty_tier  ENUM('BRONZE','SILVER','GOLD','PLATINUM') NOT NULL DEFAULT 'BRONZE',
    joined_at     DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    is_active     TINYINT(1)     NOT NULL DEFAULT 1,
    PRIMARY KEY (user_id),
    UNIQUE KEY uq_user_email (email),
    INDEX idx_user_tier  (loyalty_tier),
    INDEX idx_user_spent (total_spent)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS products (
    product_id    INT            NOT NULL AUTO_INCREMENT,
    product_name  VARCHAR(200)   NOT NULL,
    category      VARCHAR(100)   NOT NULL,
    unit_price    DECIMAL(10,2)  NOT NULL,
    stock_qty     INT            NOT NULL DEFAULT 0,
    reorder_level INT            NOT NULL DEFAULT 10,
    is_active     TINYINT(1)     NOT NULL DEFAULT 1,
    created_at    DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (product_id),
    INDEX idx_prod_category (category),
    INDEX idx_prod_price    (unit_price)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS orders (
    order_id      INT            NOT NULL AUTO_INCREMENT,
    user_id       INT            NOT NULL,
    total_amount  DECIMAL(12,2)  NOT NULL DEFAULT 0.00,
    status        ENUM('PENDING','PROCESSING','SHIPPED','DELIVERED','CANCELLED')
                                 NOT NULL DEFAULT 'PENDING',
    order_date    DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    shipped_date  DATETIME,
    notes         TEXT,
    PRIMARY KEY (order_id),
    INDEX idx_ord_user   (user_id),
    INDEX idx_ord_status (status),
    INDEX idx_ord_date   (order_date),
    CONSTRAINT fk_orders_user FOREIGN KEY (user_id) REFERENCES users (user_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Operations control table
CREATE TABLE IF NOT EXISTS operations (
    operation_id     INT           NOT NULL AUTO_INCREMENT,
    operation_type   ENUM(
                       'AGGREGATE',
                       'ARITHMETIC',
                       'INSERT',
                       'UPDATE',
                       'DELETE',
                       'ALTER'
                     )             NOT NULL,
    target_table     VARCHAR(128)  NOT NULL,
    target_column    VARCHAR(128),
    source_column    VARCHAR(128),
    operation_name   VARCHAR(50)   NOT NULL,
    op_value         VARCHAR(500),
    condition_clause VARCHAR(1000),
    status           ENUM('PENDING','RUNNING','DONE','ERROR')
                     NOT NULL DEFAULT 'PENDING',
    result_value     TEXT,
    error_message    TEXT,
    created_at       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    executed_at      DATETIME,
    execution_ms     INT,
    PRIMARY KEY (operation_id),
    INDEX idx_ops_status (status),
    INDEX idx_ops_type   (operation_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Audit log
CREATE TABLE IF NOT EXISTS execution_log (
    log_id        INT          NOT NULL AUTO_INCREMENT,
    operation_id  INT          NOT NULL,
    executed_sql  TEXT         NOT NULL,
    result_value  TEXT,
    status        ENUM('SUCCESS','ERROR') NOT NULL,
    error_message TEXT,
    executed_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    execution_ms  INT,
    PRIMARY KEY (log_id),
    INDEX idx_log_op     (operation_id),
    INDEX idx_log_status (status),
    INDEX idx_log_time   (executed_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ── 2. Stored Procedures & Functions ───────────────────────

DELIMITER $$

DROP FUNCTION IF EXISTS validate_table $$
CREATE FUNCTION validate_table(p_table VARCHAR(128))
RETURNS TINYINT READS SQL DATA DETERMINISTIC
BEGIN
    DECLARE v_count TINYINT DEFAULT 0;
    SELECT COUNT(*) INTO v_count FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = p_table AND TABLE_TYPE = 'BASE TABLE';
    RETURN v_count;
END $$

DROP FUNCTION IF EXISTS validate_column $$
CREATE FUNCTION validate_column(p_table VARCHAR(128), p_col VARCHAR(128))
RETURNS TINYINT READS SQL DATA DETERMINISTIC
BEGIN
    DECLARE v_count TINYINT DEFAULT 0;
    SELECT COUNT(*) INTO v_count FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = p_table AND COLUMN_NAME = p_col;
    RETURN v_count;
END $$

DROP FUNCTION IF EXISTS is_numeric_column $$
CREATE FUNCTION is_numeric_column(p_table VARCHAR(128), p_col VARCHAR(128))
RETURNS TINYINT READS SQL DATA DETERMINISTIC
BEGIN
    DECLARE v_count TINYINT DEFAULT 0;
    SELECT COUNT(*) INTO v_count FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = p_table AND COLUMN_NAME = p_col
      AND DATA_TYPE IN ('tinyint','smallint','mediumint','int','bigint','decimal','numeric','float','double','real');
    RETURN v_count;
END $$

-- ── handle_aggregate ───────────────────────────────────────
DROP PROCEDURE IF EXISTS handle_aggregate $$
CREATE PROCEDURE handle_aggregate(
    IN p_op_id INT, IN p_table VARCHAR(128), IN p_column VARCHAR(128),
    IN p_op_name VARCHAR(50), IN p_condition VARCHAR(1000),
    OUT p_result TEXT, OUT p_error TEXT)
BEGIN
    DECLARE v_sql TEXT; DECLARE v_where TEXT DEFAULT '';
    DECLARE v_start_ms BIGINT; DECLARE v_exec_ms INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN GET DIAGNOSTICS CONDITION 1 p_error = MESSAGE_TEXT; SET p_result = NULL; END;
    IF p_op_name NOT IN ('AVG','SUM','COUNT','MIN','MAX') THEN SET p_error = CONCAT('Unsupported aggregate: ',p_op_name); LEAVE proc_label; END IF;
    IF validate_table(p_table) = 0 THEN SET p_error = CONCAT('Table not found: ',p_table); LEAVE proc_label; END IF;
    IF p_op_name != 'COUNT' AND validate_column(p_table, p_column) = 0 THEN SET p_error = CONCAT('Column not found: ',p_column); LEAVE proc_label; END IF;
    IF p_op_name IN ('AVG','SUM','MIN','MAX') AND is_numeric_column(p_table, p_column) = 0 THEN SET p_error = CONCAT('Non-numeric column: ',p_column); LEAVE proc_label; END IF;
    IF p_condition IS NOT NULL AND TRIM(p_condition) != '' THEN SET v_where = CONCAT(' WHERE ', p_condition); END IF;
    IF p_op_name = 'COUNT' THEN SET v_sql = CONCAT('SELECT COUNT(*) INTO @agg_result FROM `',p_table,'`',v_where);
    ELSE SET v_sql = CONCAT('SELECT ',p_op_name,'(`',p_column,'`) INTO @agg_result FROM `',p_table,'`',v_where); END IF;
    SET v_start_ms = UNIX_TIMESTAMP(NOW(3)) * 1000;
    PREPARE stmt FROM v_sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
    SET v_exec_ms = CAST((UNIX_TIMESTAMP(NOW(3)) * 1000 - v_start_ms) AS INT);
    SET p_result = CAST(@agg_result AS CHAR);
    INSERT INTO execution_log (operation_id,executed_sql,result_value,status,executed_at,execution_ms) VALUES (p_op_id,v_sql,p_result,'SUCCESS',NOW(),v_exec_ms);
    proc_label: BEGIN END;
END $$

-- ── handle_arithmetic ──────────────────────────────────────
DROP PROCEDURE IF EXISTS handle_arithmetic $$
CREATE PROCEDURE handle_arithmetic(
    IN p_op_id INT, IN p_table VARCHAR(128), IN p_col VARCHAR(128),
    IN p_src_col VARCHAR(128), IN p_op_name VARCHAR(50),
    IN p_value VARCHAR(500), IN p_condition VARCHAR(1000),
    OUT p_result TEXT, OUT p_error TEXT)
BEGIN
    DECLARE v_sql TEXT; DECLARE v_op_sym CHAR(1); DECLARE v_where TEXT DEFAULT '';
    DECLARE v_start_ms BIGINT; DECLARE v_exec_ms INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN GET DIAGNOSTICS CONDITION 1 p_error = MESSAGE_TEXT; SET p_result = NULL; END;
    CASE p_op_name WHEN 'ADD' THEN SET v_op_sym='+'; WHEN 'SUBTRACT' THEN SET v_op_sym='-'; WHEN 'MULTIPLY' THEN SET v_op_sym='*'; WHEN 'DIVIDE' THEN SET v_op_sym='/'; ELSE SET p_error=CONCAT('Unsupported: ',p_op_name); LEAVE proc_label; END CASE;
    IF validate_table(p_table)=0 THEN SET p_error=CONCAT('Table not found: ',p_table); LEAVE proc_label; END IF;
    IF validate_column(p_table,p_col)=0 THEN SET p_error=CONCAT('Column not found: ',p_col); LEAVE proc_label; END IF;
    IF is_numeric_column(p_table,p_col)=0 THEN SET p_error=CONCAT('Non-numeric: ',p_col); LEAVE proc_label; END IF;
    IF p_op_name='DIVIDE' AND (p_value IS NULL OR CAST(p_value AS DECIMAL(30,10))=0) THEN SET p_error='DIVIDE by zero'; LEAVE proc_label; END IF;
    IF p_condition IS NOT NULL AND TRIM(p_condition)!='' THEN SET v_where=CONCAT(' WHERE ',p_condition); END IF;
    SET v_sql = CONCAT('UPDATE `',p_table,'` SET `',p_col,'` = `',p_src_col,'` ',v_op_sym,' ',p_value,v_where);
    SET v_start_ms = UNIX_TIMESTAMP(NOW(3)) * 1000;
    PREPARE stmt FROM v_sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
    SET v_exec_ms = CAST((UNIX_TIMESTAMP(NOW(3)) * 1000 - v_start_ms) AS INT);
    SET p_result = CONCAT('Rows affected: ',ROW_COUNT());
    INSERT INTO execution_log (operation_id,executed_sql,result_value,status,executed_at,execution_ms) VALUES (p_op_id,v_sql,p_result,'SUCCESS',NOW(),v_exec_ms);
    proc_label: BEGIN END;
END $$

-- ── handle_update ──────────────────────────────────────────
DROP PROCEDURE IF EXISTS handle_update $$
CREATE PROCEDURE handle_update(
    IN p_op_id INT, IN p_table VARCHAR(128), IN p_set_expr VARCHAR(500),
    IN p_condition VARCHAR(1000), OUT p_result TEXT, OUT p_error TEXT)
BEGIN
    DECLARE v_sql TEXT; DECLARE v_where TEXT DEFAULT '';
    DECLARE v_start_ms BIGINT; DECLARE v_exec_ms INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN GET DIAGNOSTICS CONDITION 1 p_error = MESSAGE_TEXT; SET p_result = NULL; END;
    IF validate_table(p_table)=0 THEN SET p_error=CONCAT('Table not found: ',p_table); LEAVE proc_label; END IF;
    IF p_set_expr IS NULL OR TRIM(p_set_expr)='' THEN SET p_error='SET clause empty'; LEAVE proc_label; END IF;
    IF p_condition IS NOT NULL AND TRIM(p_condition)!='' THEN SET v_where=CONCAT(' WHERE ',p_condition); END IF;
    SET v_sql = CONCAT('UPDATE `',p_table,'` SET ',p_set_expr,v_where);
    SET v_start_ms = UNIX_TIMESTAMP(NOW(3)) * 1000;
    PREPARE stmt FROM v_sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
    SET v_exec_ms = CAST((UNIX_TIMESTAMP(NOW(3)) * 1000 - v_start_ms) AS INT);
    SET p_result = CONCAT('Rows affected: ',ROW_COUNT());
    INSERT INTO execution_log (operation_id,executed_sql,result_value,status,executed_at,execution_ms) VALUES (p_op_id,v_sql,p_result,'SUCCESS',NOW(),v_exec_ms);
    proc_label: BEGIN END;
END $$

-- ── handle_delete ──────────────────────────────────────────
DROP PROCEDURE IF EXISTS handle_delete $$
CREATE PROCEDURE handle_delete(
    IN p_op_id INT, IN p_table VARCHAR(128),
    IN p_condition VARCHAR(1000), OUT p_result TEXT, OUT p_error TEXT)
BEGIN
    DECLARE v_sql TEXT; DECLARE v_start_ms BIGINT; DECLARE v_exec_ms INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN GET DIAGNOSTICS CONDITION 1 p_error = MESSAGE_TEXT; SET p_result = NULL; END;
    IF validate_table(p_table)=0 THEN SET p_error=CONCAT('Table not found: ',p_table); LEAVE proc_label; END IF;
    IF p_condition IS NULL OR TRIM(p_condition)='' THEN SET p_error='DELETE without WHERE is forbidden'; LEAVE proc_label; END IF;
    SET v_sql = CONCAT('DELETE FROM `',p_table,'` WHERE ',p_condition);
    SET v_start_ms = UNIX_TIMESTAMP(NOW(3)) * 1000;
    PREPARE stmt FROM v_sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
    SET v_exec_ms = CAST((UNIX_TIMESTAMP(NOW(3)) * 1000 - v_start_ms) AS INT);
    SET p_result = CONCAT('Rows deleted: ',ROW_COUNT());
    INSERT INTO execution_log (operation_id,executed_sql,result_value,status,executed_at,execution_ms) VALUES (p_op_id,v_sql,p_result,'SUCCESS',NOW(),v_exec_ms);
    proc_label: BEGIN END;
END $$

-- ── handle_insert ──────────────────────────────────────────
DROP PROCEDURE IF EXISTS handle_insert $$
CREATE PROCEDURE handle_insert(
    IN p_op_id INT, IN p_table VARCHAR(128),
    IN p_values VARCHAR(500), OUT p_result TEXT, OUT p_error TEXT)
BEGIN
    DECLARE v_sql TEXT; DECLARE v_start_ms BIGINT; DECLARE v_exec_ms INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN GET DIAGNOSTICS CONDITION 1 p_error = MESSAGE_TEXT; SET p_result = NULL; END;
    IF validate_table(p_table)=0 THEN SET p_error=CONCAT('Table not found: ',p_table); LEAVE proc_label; END IF;
    IF p_values IS NULL OR TRIM(p_values)='' THEN SET p_error='VALUES tuple empty'; LEAVE proc_label; END IF;
    SET v_sql = CONCAT('INSERT INTO `',p_table,'` VALUES ',p_values);
    SET v_start_ms = UNIX_TIMESTAMP(NOW(3)) * 1000;
    PREPARE stmt FROM v_sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
    SET v_exec_ms = CAST((UNIX_TIMESTAMP(NOW(3)) * 1000 - v_start_ms) AS INT);
    SET p_result = CONCAT('Inserted. New ID: ',LAST_INSERT_ID());
    INSERT INTO execution_log (operation_id,executed_sql,result_value,status,executed_at,execution_ms) VALUES (p_op_id,v_sql,p_result,'SUCCESS',NOW(),v_exec_ms);
    proc_label: BEGIN END;
END $$

-- ── handle_alter ───────────────────────────────────────────
DROP PROCEDURE IF EXISTS handle_alter $$
CREATE PROCEDURE handle_alter(
    IN p_op_id INT, IN p_table VARCHAR(128), IN p_op_name VARCHAR(50),
    IN p_col_def VARCHAR(500), OUT p_result TEXT, OUT p_error TEXT)
BEGIN
    DECLARE v_sql TEXT; DECLARE v_start_ms BIGINT; DECLARE v_exec_ms INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN GET DIAGNOSTICS CONDITION 1 p_error = MESSAGE_TEXT; SET p_result = NULL; END;
    IF validate_table(p_table)=0 THEN SET p_error=CONCAT('Table not found: ',p_table); LEAVE proc_label; END IF;
    IF p_op_name NOT IN ('ADD_COLUMN') THEN SET p_error=CONCAT('Unsupported ALTER: ',p_op_name); LEAVE proc_label; END IF;
    IF p_col_def IS NULL OR TRIM(p_col_def)='' THEN SET p_error='Column definition empty'; LEAVE proc_label; END IF;
    SET v_sql = CONCAT('ALTER TABLE `',p_table,'` ADD COLUMN ',p_col_def);
    SET v_start_ms = UNIX_TIMESTAMP(NOW(3)) * 1000;
    PREPARE stmt FROM v_sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
    SET v_exec_ms = CAST((UNIX_TIMESTAMP(NOW(3)) * 1000 - v_start_ms) AS INT);
    SET p_result = 'ALTER executed successfully';
    INSERT INTO execution_log (operation_id,executed_sql,result_value,status,executed_at,execution_ms) VALUES (p_op_id,v_sql,p_result,'SUCCESS',NOW(),v_exec_ms);
    proc_label: BEGIN END;
END $$

-- ── process_operations  (MAIN ENTRY POINT) ─────────────────
DROP PROCEDURE IF EXISTS process_operations $$
CREATE PROCEDURE process_operations()
BEGIN
    DECLARE v_op_id INT; DECLARE v_op_type VARCHAR(50); DECLARE v_op_name VARCHAR(50);
    DECLARE v_table VARCHAR(128); DECLARE v_col VARCHAR(128); DECLARE v_src_col VARCHAR(128);
    DECLARE v_value VARCHAR(500); DECLARE v_condition VARCHAR(1000);
    DECLARE v_done TINYINT DEFAULT 0;
    DECLARE v_result TEXT; DECLARE v_error TEXT;
    DECLARE v_start_ms BIGINT; DECLARE v_exec_ms INT;
    DECLARE v_total INT DEFAULT 0; DECLARE v_success INT DEFAULT 0; DECLARE v_failed INT DEFAULT 0;

    DECLARE cur CURSOR FOR
        SELECT operation_id, operation_type, operation_name, target_table,
               target_column, source_column, op_value, condition_clause
        FROM   operations WHERE status = 'PENDING' ORDER BY operation_id;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
    OPEN cur;

    read_loop: LOOP
        FETCH cur INTO v_op_id, v_op_type, v_op_name, v_table, v_col, v_src_col, v_value, v_condition;
        IF v_done THEN LEAVE read_loop; END IF;
        SET v_total=v_total+1; SET v_result=NULL; SET v_error=NULL;
        SET v_start_ms = UNIX_TIMESTAMP(NOW(3)) * 1000;

        UPDATE operations SET status='RUNNING' WHERE operation_id=v_op_id;

        CASE v_op_type
            WHEN 'AGGREGATE'  THEN CALL handle_aggregate(v_op_id,v_table,v_col,v_op_name,v_condition,v_result,v_error);
            WHEN 'ARITHMETIC' THEN CALL handle_arithmetic(v_op_id,v_table,v_col,v_src_col,v_op_name,v_value,v_condition,v_result,v_error);
            WHEN 'UPDATE'     THEN CALL handle_update(v_op_id,v_table,v_value,v_condition,v_result,v_error);
            WHEN 'DELETE'     THEN CALL handle_delete(v_op_id,v_table,v_condition,v_result,v_error);
            WHEN 'INSERT'     THEN CALL handle_insert(v_op_id,v_table,v_value,v_result,v_error);
            WHEN 'ALTER'      THEN CALL handle_alter(v_op_id,v_table,v_op_name,v_value,v_result,v_error);
            ELSE SET v_error = CONCAT('Unknown operation_type: ',v_op_type);
        END CASE;

        SET v_exec_ms = CAST((UNIX_TIMESTAMP(NOW(3)) * 1000 - v_start_ms) AS INT);

        IF v_error IS NULL THEN
            UPDATE operations SET status='DONE', result_value=v_result, error_message=NULL,
                executed_at=NOW(), execution_ms=v_exec_ms WHERE operation_id=v_op_id;
            SET v_success=v_success+1;
        ELSE
            UPDATE operations SET status='ERROR', result_value=NULL, error_message=v_error,
                executed_at=NOW(), execution_ms=v_exec_ms WHERE operation_id=v_op_id;
            INSERT INTO execution_log (operation_id,executed_sql,result_value,status,error_message,executed_at,execution_ms)
            VALUES (v_op_id,CONCAT('TYPE=',v_op_type,' TABLE=',v_table),NULL,'ERROR',v_error,NOW(),v_exec_ms);
            SET v_failed=v_failed+1;
        END IF;
    END LOOP;

    CLOSE cur;
    SELECT v_total AS total_processed, v_success AS successful, v_failed AS failed, NOW() AS completed_at;
END $$

-- ── Utilities ──────────────────────────────────────────────
DROP PROCEDURE IF EXISTS reset_operations $$
CREATE PROCEDURE reset_operations()
BEGIN
    UPDATE operations SET status='PENDING', result_value=NULL, error_message=NULL,
        executed_at=NULL, execution_ms=NULL WHERE status IN ('DONE','ERROR');
    TRUNCATE TABLE execution_log;
    SELECT ROW_COUNT() AS operations_reset;
END $$

DROP PROCEDURE IF EXISTS show_results $$
CREATE PROCEDURE show_results()
BEGIN
    SELECT operation_id, operation_type, operation_name, target_table,
           target_column, status, result_value, error_message, execution_ms, executed_at
    FROM   operations ORDER BY operation_id;
END $$

DELIMITER ;


-- ── 3. Seed Data ───────────────────────────────────────────

INSERT INTO departments (department_name, budget, location) VALUES
  ('Engineering',850000.00,'New York'),('Marketing',320000.00,'Los Angeles'),
  ('Human Resources',210000.00,'Chicago'),('Finance',430000.00,'New York'),
  ('Sales',510000.00,'Dallas'),('Customer Support',180000.00,'Austin'),
  ('Product',390000.00,'San Francisco'),('Data & Analytics',460000.00,'Seattle');

INSERT INTO employees (full_name, email, department, job_title, salary, hire_date) VALUES
  ('Alice Johnson','alice.johnson@corp.com','Engineering','Senior Engineer',95000.00,'2020-03-15'),
  ('Bob Martinez','bob.martinez@corp.com','Engineering','Junior Engineer',62000.00,'2022-07-01'),
  ('Carol White','carol.white@corp.com','Marketing','Marketing Manager',78000.00,'2019-11-20'),
  ('David Lee','david.lee@corp.com','Finance','Financial Analyst',72000.00,'2021-01-10'),
  ('Emma Davis','emma.davis@corp.com','Human Resources','HR Specialist',58000.00,'2021-06-05'),
  ('Frank Wilson','frank.wilson@corp.com','Sales','Sales Executive',65000.00,'2020-09-14'),
  ('Grace Thompson','grace.thompson@corp.com','Engineering','DevOps Engineer',88000.00,'2019-04-22'),
  ('Henry Brown','henry.brown@corp.com','Product','Product Manager',105000.00,'2018-12-01'),
  ('Irene Clark','irene.clark@corp.com','Data & Analytics','Data Scientist',98000.00,'2020-02-17'),
  ('James Lewis','james.lewis@corp.com','Customer Support','Support Lead',52000.00,'2022-03-08'),
  ('Karen Walker','karen.walker@corp.com','Engineering','Staff Engineer',115000.00,'2017-08-30'),
  ('Liam Hall','liam.hall@corp.com','Marketing','Content Strategist',61000.00,'2021-10-12'),
  ('Mia Allen','mia.allen@corp.com','Finance','Senior Accountant',80000.00,'2019-07-25'),
  ('Noah Young','noah.young@corp.com','Data & Analytics','ML Engineer',102000.00,'2020-05-19'),
  ('Olivia King','olivia.king@corp.com','Sales','Account Manager',70000.00,'2021-04-03'),
  ('Peter Wright','peter.wright@corp.com','Engineering','Backend Engineer',84000.00,'2020-11-09'),
  ('Quinn Scott','quinn.scott@corp.com','Product','UX Designer',76000.00,'2021-08-15'),
  ('Rachel Green','rachel.green@corp.com','Human Resources','Recruiter',55000.00,'2022-01-20'),
  ('Samuel Adams','samuel.adams@corp.com','Finance','CFO',145000.00,'2016-03-01'),
  ('Tina Baker','tina.baker@corp.com','Customer Support','Support Agent',45000.00,'2023-02-14'),
  ('Umar Hassan','umar.hassan@corp.com','Engineering','Security Engineer',92000.00,'2019-09-10'),
  ('Vera Patel','vera.patel@corp.com','Data & Analytics','Data Analyst',74000.00,'2021-12-05'),
  ('Walter Ross','walter.ross@corp.com','Sales','Sales Director',120000.00,'2017-05-22'),
  ('Xena Murphy','xena.murphy@corp.com','Marketing','Growth Hacker',68000.00,'2022-06-18'),
  ('Yusuf Ibrahim','yusuf.ibrahim@corp.com','Engineering','Frontend Engineer',79000.00,'2021-03-27'),
  ('Zoe Campbell','zoe.campbell@corp.com','Product','Product Owner',90000.00,'2020-07-11'),
  ('Aaron Mitchell','aaron.mitchell@corp.com','Finance','Tax Specialist',69000.00,'2022-09-01'),
  ('Bella Rivera','bella.rivera@corp.com','Marketing','Brand Manager',73000.00,'2020-10-14'),
  ('Carlos Torres','carlos.torres@corp.com','Engineering','QA Engineer',67000.00,'2021-05-30'),
  ('Diana Phillips','diana.phillips@corp.com','Data & Analytics','BI Developer',81000.00,'2019-02-28'),
  ('Ethan Evans','ethan.evans@corp.com','Sales','Inside Sales Rep',58000.00,'2023-01-09'),
  ('Fiona Turner','fiona.turner@corp.com','Customer Support','CS Manager',63000.00,'2020-08-03'),
  ('George Parker','george.parker@corp.com','Engineering','Platform Engineer',96000.00,'2018-11-15'),
  ('Hannah Collins','hannah.collins@corp.com','Human Resources','HR Manager',75000.00,'2019-06-10'),
  ('Ivan Stewart','ivan.stewart@corp.com','Product','Technical PM',99000.00,'2020-01-22'),
  ('Julia Sanchez','julia.sanchez@corp.com','Marketing','SEO Specialist',60000.00,'2022-04-07'),
  ('Kevin Morris','kevin.morris@corp.com','Finance','Budget Analyst',66000.00,'2021-11-18'),
  ('Laura Rogers','laura.rogers@corp.com','Data & Analytics','Data Engineer',89000.00,'2020-04-25'),
  ('Michael Reed','michael.reed@corp.com','Engineering','CTO',165000.00,'2015-06-01'),
  ('Nancy Cook','nancy.cook@corp.com','Customer Support','Training Specialist',50000.00,'2023-03-20');

INSERT INTO users (full_name, email, country, total_spent, loyalty_tier) VALUES
  ('Sophie Turner','sophie.t@mail.com','US',12450.00,'GOLD'),
  ('Jack Carter','jack.c@mail.com','UK',3200.00,'SILVER'),
  ('Amara Diallo','amara.d@mail.com','FR',8750.00,'GOLD'),
  ('Raj Kapoor','raj.k@mail.com','IN',25600.00,'PLATINUM'),
  ('Emily Zhang','emily.z@mail.com','US',980.00,'BRONZE'),
  ('Marcus Stone','marcus.s@mail.com','US',4300.00,'SILVER'),
  ('Fatima Al-Hassan','fatima.h@mail.com','AE',18900.00,'PLATINUM'),
  ('Diego Reyes','diego.r@mail.com','MX',2100.00,'SILVER'),
  ('Anna Novak','anna.n@mail.com','PL',550.00,'BRONZE'),
  ('Chen Wei','chen.w@mail.com','CN',32100.00,'PLATINUM'),
  ('Isabella Russo','isabella.r@mail.com','IT',7800.00,'GOLD'),
  ('Luca Ferrari','luca.f@mail.com','IT',1650.00,'SILVER'),
  ('Priya Sharma','priya.s@mail.com','IN',9900.00,'GOLD'),
  ('Tom Nguyen','tom.n@mail.com','US',320.00,'BRONZE'),
  ('Maria Garcia','maria.g@mail.com','ES',5600.00,'SILVER'),
  ('Oliver Brown','oliver.b@mail.com','AU',14200.00,'GOLD'),
  ('Yuki Tanaka','yuki.t@mail.com','JP',22400.00,'PLATINUM'),
  ('Sara Ahmed','sara.a@mail.com','EG',1100.00,'BRONZE'),
  ('Chris Evans','chris.e@mail.com','US',6700.00,'SILVER'),
  ('Natasha Ivanova','natasha.i@mail.com','RU',3900.00,'SILVER'),
  ('Ben Thompson','ben.th@mail.com','US',11300.00,'GOLD'),
  ('Mei Liu','mei.l@mail.com','CN',4100.00,'SILVER'),
  ('Patrick Murphy','patrick.m@mail.com','IE',2800.00,'SILVER'),
  ('Zara Khan','zara.k@mail.com','PK',700.00,'BRONZE'),
  ('Henri Dumont','henri.d@mail.com','FR',9200.00,'GOLD'),
  ('Kim Soo-Jin','kim.sj@mail.com','KR',16700.00,'PLATINUM'),
  ('Lucas Oliveira','lucas.o@mail.com','BR',3400.00,'SILVER'),
  ('Nina Kowalski','nina.k@mail.com','PL',890.00,'BRONZE'),
  ('Max Schneider','max.s@mail.com','DE',7300.00,'GOLD'),
  ('Aisha Mwangi','aisha.m@mail.com','KE',1950.00,'SILVER');

INSERT INTO products (product_name, category, unit_price, stock_qty, reorder_level) VALUES
  ('MacBook Pro 14"','Electronics',1999.99,45,5),
  ('iPhone 15 Pro','Electronics',1199.00,80,10),
  ('Sony WH-1000XM5 Headphones','Electronics',349.99,120,20),
  ('Samsung 4K Monitor 27"','Electronics',599.00,60,8),
  ('Logitech MX Master 3S','Electronics',99.99,200,30),
  ('Ergonomic Office Chair','Furniture',449.00,35,5),
  ('Standing Desk 60"','Furniture',799.00,20,3),
  ('Bookshelf 5-Tier','Furniture',189.99,50,10),
  ('Wireless Charging Pad','Accessories',39.99,350,50),
  ('USB-C Hub 7-in-1','Accessories',59.99,280,40),
  ('Python Crash Course Book','Books',39.99,150,25),
  ('Clean Code Book','Books',45.00,130,20),
  ('Mechanical Keyboard TKL','Electronics',129.99,175,25),
  ('Webcam 4K 60fps','Electronics',199.99,90,15),
  ('LED Desk Lamp','Accessories',49.99,220,35),
  ('Noise Cancelling Earbuds','Electronics',249.00,110,20),
  ('Smart Watch Series 9','Wearables',399.00,65,10),
  ('Fitness Tracker Band','Wearables',99.00,160,25),
  ('Portable SSD 1TB','Electronics',109.99,200,30),
  ('Drawing Tablet A5','Electronics',199.99,75,12),
  ('Coffee Maker Pro','Appliances',149.99,95,15),
  ('Air Purifier HEPA','Appliances',299.00,45,8),
  ('Yoga Mat Premium','Sports',59.99,300,50),
  ('Resistance Bands Set','Sports',24.99,400,60),
  ('Whey Protein Powder 2kg','Health',59.99,180,30);

INSERT INTO orders (user_id, total_amount, status, order_date, shipped_date) VALUES
  (1,1999.99,'DELIVERED','2024-01-05 10:23:00','2024-01-07 08:00:00'),
  (2,349.99,'DELIVERED','2024-01-08 14:15:00','2024-01-10 09:00:00'),
  (3,799.00,'SHIPPED','2024-01-12 09:05:00','2024-01-14 11:00:00'),
  (4,1199.00,'DELIVERED','2024-01-15 16:40:00','2024-01-17 10:00:00'),
  (5,59.99,'CANCELLED','2024-01-18 11:30:00',NULL),
  (6,449.00,'DELIVERED','2024-01-20 13:55:00','2024-01-22 09:30:00'),
  (7,599.00,'PROCESSING','2024-01-22 08:10:00',NULL),
  (8,199.99,'DELIVERED','2024-01-25 17:20:00','2024-01-27 12:00:00'),
  (9,99.99,'PENDING','2024-01-28 10:00:00',NULL),
  (10,2599.99,'DELIVERED','2024-02-01 09:45:00','2024-02-03 08:00:00'),
  (11,399.00,'DELIVERED','2024-02-03 14:30:00','2024-02-05 11:00:00'),
  (12,45.00,'DELIVERED','2024-02-06 11:10:00','2024-02-08 09:00:00'),
  (13,1199.00,'SHIPPED','2024-02-10 15:50:00','2024-02-12 10:00:00'),
  (14,39.99,'DELIVERED','2024-02-14 12:05:00','2024-02-16 14:00:00'),
  (15,249.00,'DELIVERED','2024-02-18 16:25:00','2024-02-20 11:30:00'),
  (16,799.00,'PROCESSING','2024-02-22 09:35:00',NULL),
  (17,1999.99,'DELIVERED','2024-02-25 10:40:00','2024-02-27 09:00:00'),
  (18,129.99,'DELIVERED','2024-03-01 13:15:00','2024-03-03 10:00:00'),
  (19,599.00,'SHIPPED','2024-03-05 08:50:00','2024-03-07 11:00:00'),
  (20,99.00,'DELIVERED','2024-03-08 14:20:00','2024-03-10 09:30:00'),
  (1,349.99,'DELIVERED','2024-03-12 11:00:00','2024-03-14 10:00:00'),
  (4,2199.99,'DELIVERED','2024-03-15 16:05:00','2024-03-17 08:00:00'),
  (7,449.00,'CANCELLED','2024-03-18 09:30:00',NULL),
  (10,399.00,'DELIVERED','2024-03-22 14:45:00','2024-03-24 11:00:00'),
  (13,299.00,'PENDING','2024-03-26 10:10:00',NULL),
  (17,1199.00,'DELIVERED','2024-04-01 08:25:00','2024-04-03 09:00:00'),
  (21,149.99,'DELIVERED','2024-04-04 15:30:00','2024-04-06 12:00:00'),
  (22,59.99,'DELIVERED','2024-04-07 11:20:00','2024-04-09 10:00:00'),
  (23,199.99,'SHIPPED','2024-04-10 13:55:00','2024-04-12 11:00:00'),
  (24,24.99,'DELIVERED','2024-04-13 09:10:00','2024-04-15 09:30:00'),
  (25,799.00,'DELIVERED','2024-04-16 16:40:00','2024-04-18 10:00:00'),
  (26,1599.99,'PROCESSING','2024-04-20 10:15:00',NULL),
  (27,109.99,'DELIVERED','2024-04-23 14:05:00','2024-04-25 11:00:00'),
  (28,49.99,'DELIVERED','2024-04-26 12:30:00','2024-04-28 09:00:00'),
  (29,299.00,'CANCELLED','2024-05-02 09:50:00',NULL),
  (30,449.00,'DELIVERED','2024-05-06 15:20:00','2024-05-08 10:00:00'),
  (2,599.00,'DELIVERED','2024-05-10 11:35:00','2024-05-12 09:30:00'),
  (5,1999.99,'SHIPPED','2024-05-14 08:45:00','2024-05-16 11:00:00'),
  (8,249.00,'DELIVERED','2024-05-18 14:10:00','2024-05-20 10:00:00'),
  (11,399.00,'PENDING','2024-05-22 10:25:00',NULL),
  (14,99.99,'DELIVERED','2024-05-26 16:55:00','2024-05-28 09:00:00'),
  (18,149.99,'DELIVERED','2024-06-01 09:15:00','2024-06-03 11:00:00'),
  (20,2999.99,'DELIVERED','2024-06-05 13:40:00','2024-06-07 10:00:00'),
  (3,199.99,'DELIVERED','2024-06-09 11:50:00','2024-06-11 09:30:00'),
  (9,449.00,'PROCESSING','2024-06-12 14:30:00',NULL),
  (15,1199.00,'DELIVERED','2024-06-16 08:05:00','2024-06-18 10:00:00'),
  (19,59.99,'DELIVERED','2024-06-20 15:45:00','2024-06-22 09:00:00'),
  (23,799.00,'SHIPPED','2024-06-24 10:20:00','2024-06-26 11:30:00'),
  (27,399.00,'DELIVERED','2024-06-28 13:35:00','2024-06-30 09:00:00'),
  (29,249.00,'DELIVERED','2024-07-02 11:00:00','2024-07-04 10:00:00');

-- ── 4. Seed Operations (all types, all PENDING) ─────────────

INSERT INTO operations
  (operation_type, target_table, target_column, source_column,
   operation_name, op_value, condition_clause, status)
VALUES
  -- Aggregations
  ('AGGREGATE','employees','salary',NULL,'AVG',NULL,NULL,'PENDING'),
  ('AGGREGATE','employees','salary',NULL,'SUM',NULL,NULL,'PENDING'),
  ('AGGREGATE','employees','salary',NULL,'MAX',NULL,'department = ''Engineering''','PENDING'),
  ('AGGREGATE','employees','salary',NULL,'MIN',NULL,NULL,'PENDING'),
  ('AGGREGATE','orders','total_amount',NULL,'COUNT',NULL,'status = ''DELIVERED''','PENDING'),
  ('AGGREGATE','orders','total_amount',NULL,'SUM',NULL,'status = ''DELIVERED''','PENDING'),

  -- Arithmetic
  ('ARITHMETIC','employees','salary','salary','ADD','500','department = ''Customer Support''','PENDING'),
  ('ARITHMETIC','employees','salary','salary','MULTIPLY','1.10','department = ''Engineering''','PENDING'),
  ('ARITHMETIC','products','stock_qty','stock_qty','SUBTRACT','5','category = ''Electronics''','PENDING'),
  ('ARITHMETIC','users','total_spent','total_spent','ADD','100','loyalty_tier = ''BRONZE''','PENDING'),

  -- Updates
  ('UPDATE','employees','job_title',NULL,'UPDATE','job_title = ''Principal Engineer''','employee_id = 1','PENDING'),
  ('UPDATE','orders','status',NULL,'UPDATE','status = ''SHIPPED''','status = ''PROCESSING'' AND order_date < ''2024-04-01''','PENDING'),

  -- Delete (safe – has WHERE)
  ('DELETE','orders',NULL,NULL,'DELETE',NULL,'status = ''CANCELLED'' AND order_date < ''2024-04-01''','PENDING'),

  -- Insert
  ('INSERT','employees',NULL,NULL,'INSERT',
   '(NULL, ''Test Employee'', ''test.emp@corp.com'', ''Engineering'', ''Intern'', 35000.00, ''2024-07-01'', 1, NOW(), NOW())',
   NULL,'PENDING'),

  -- Alter
  ('ALTER','employees',NULL,NULL,'ADD_COLUMN',
   'performance_score TINYINT DEFAULT 0 COMMENT ''Annual review score 0-10''',
   NULL,'PENDING');
