-- =============================================================
--  schema.sql  |  ecommerce_db
--  Creates: business tables + operations control table + audit log
-- =============================================================

USE ecommerce_db;

-- -----------------------------------------------------------
-- 1. BUSINESS TABLES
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

-- -----------------------------------------------------------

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

-- -----------------------------------------------------------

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

-- -----------------------------------------------------------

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

-- -----------------------------------------------------------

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

-- -----------------------------------------------------------
-- 2. OPERATIONS CONTROL TABLE  (the heart of the system)
-- -----------------------------------------------------------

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
    operation_name   VARCHAR(50)   NOT NULL
                     COMMENT 'AVG|SUM|COUNT|MIN|MAX|ADD|SUBTRACT|MULTIPLY|DIVIDE|INSERT|UPDATE|DELETE|ADD_COLUMN',
    op_value         VARCHAR(500)
                     COMMENT 'Literal value, SET clause fragment, or column definition',
    condition_clause VARCHAR(1000)
                     COMMENT 'WHERE clause text (without the keyword WHERE)',
    status           ENUM('PENDING','RUNNING','DONE','ERROR')
                     NOT NULL DEFAULT 'PENDING',
    result_value     TEXT         COMMENT 'Stores aggregate results or row-count outcomes',
    error_message    TEXT,
    created_at       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    executed_at      DATETIME,
    execution_ms     INT          COMMENT 'Wall-clock execution time in milliseconds',
    PRIMARY KEY (operation_id),
    INDEX idx_ops_status (status),
    INDEX idx_ops_type   (operation_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- -----------------------------------------------------------
-- 3. AUDIT / EXECUTION LOG
-- -----------------------------------------------------------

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
