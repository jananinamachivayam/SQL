-- =============================================================
--  sample_data.sql  |  ecommerce_db
--  Realistic seed data: departments, employees, users, products, orders
-- =============================================================

USE ecommerce_db;

-- -----------------------------------------------------------
-- DEPARTMENTS
-- -----------------------------------------------------------
INSERT INTO departments (department_name, budget, location) VALUES
  ('Engineering',       850000.00, 'New York'),
  ('Marketing',         320000.00, 'Los Angeles'),
  ('Human Resources',   210000.00, 'Chicago'),
  ('Finance',           430000.00, 'New York'),
  ('Sales',             510000.00, 'Dallas'),
  ('Customer Support',  180000.00, 'Austin'),
  ('Product',           390000.00, 'San Francisco'),
  ('Data & Analytics',  460000.00, 'Seattle');

-- -----------------------------------------------------------
-- EMPLOYEES  (40 rows)
-- -----------------------------------------------------------
INSERT INTO employees (full_name, email, department, job_title, salary, hire_date) VALUES
  ('Alice Johnson',     'alice.johnson@corp.com',    'Engineering',       'Senior Engineer',        95000.00, '2020-03-15'),
  ('Bob Martinez',      'bob.martinez@corp.com',     'Engineering',       'Junior Engineer',        62000.00, '2022-07-01'),
  ('Carol White',       'carol.white@corp.com',      'Marketing',         'Marketing Manager',      78000.00, '2019-11-20'),
  ('David Lee',         'david.lee@corp.com',        'Finance',           'Financial Analyst',      72000.00, '2021-01-10'),
  ('Emma Davis',        'emma.davis@corp.com',       'Human Resources',   'HR Specialist',          58000.00, '2021-06-05'),
  ('Frank Wilson',      'frank.wilson@corp.com',     'Sales',             'Sales Executive',        65000.00, '2020-09-14'),
  ('Grace Thompson',    'grace.thompson@corp.com',   'Engineering',       'DevOps Engineer',        88000.00, '2019-04-22'),
  ('Henry Brown',       'henry.brown@corp.com',      'Product',           'Product Manager',        105000.00,'2018-12-01'),
  ('Irene Clark',       'irene.clark@corp.com',      'Data & Analytics',  'Data Scientist',         98000.00, '2020-02-17'),
  ('James Lewis',       'james.lewis@corp.com',      'Customer Support',  'Support Lead',           52000.00, '2022-03-08'),
  ('Karen Walker',      'karen.walker@corp.com',     'Engineering',       'Staff Engineer',         115000.00,'2017-08-30'),
  ('Liam Hall',         'liam.hall@corp.com',        'Marketing',         'Content Strategist',     61000.00, '2021-10-12'),
  ('Mia Allen',         'mia.allen@corp.com',        'Finance',           'Senior Accountant',      80000.00, '2019-07-25'),
  ('Noah Young',        'noah.young@corp.com',       'Data & Analytics',  'ML Engineer',            102000.00,'2020-05-19'),
  ('Olivia King',       'olivia.king@corp.com',      'Sales',             'Account Manager',        70000.00, '2021-04-03'),
  ('Peter Wright',      'peter.wright@corp.com',     'Engineering',       'Backend Engineer',       84000.00, '2020-11-09'),
  ('Quinn Scott',       'quinn.scott@corp.com',      'Product',           'UX Designer',            76000.00, '2021-08-15'),
  ('Rachel Green',      'rachel.green@corp.com',     'Human Resources',   'Recruiter',              55000.00, '2022-01-20'),
  ('Samuel Adams',      'samuel.adams@corp.com',     'Finance',           'CFO',                    145000.00,'2016-03-01'),
  ('Tina Baker',        'tina.baker@corp.com',       'Customer Support',  'Support Agent',          45000.00, '2023-02-14'),
  ('Umar Hassan',       'umar.hassan@corp.com',      'Engineering',       'Security Engineer',      92000.00, '2019-09-10'),
  ('Vera Patel',        'vera.patel@corp.com',       'Data & Analytics',  'Data Analyst',           74000.00, '2021-12-05'),
  ('Walter Ross',       'walter.ross@corp.com',      'Sales',             'Sales Director',         120000.00,'2017-05-22'),
  ('Xena Murphy',       'xena.murphy@corp.com',      'Marketing',         'Growth Hacker',          68000.00, '2022-06-18'),
  ('Yusuf Ibrahim',     'yusuf.ibrahim@corp.com',    'Engineering',       'Frontend Engineer',      79000.00, '2021-03-27'),
  ('Zoe Campbell',      'zoe.campbell@corp.com',     'Product',           'Product Owner',          90000.00, '2020-07-11'),
  ('Aaron Mitchell',    'aaron.mitchell@corp.com',   'Finance',           'Tax Specialist',         69000.00, '2022-09-01'),
  ('Bella Rivera',      'bella.rivera@corp.com',     'Marketing',         'Brand Manager',          73000.00, '2020-10-14'),
  ('Carlos Torres',     'carlos.torres@corp.com',    'Engineering',       'QA Engineer',            67000.00, '2021-05-30'),
  ('Diana Phillips',    'diana.phillips@corp.com',   'Data & Analytics',  'BI Developer',           81000.00, '2019-02-28'),
  ('Ethan Evans',       'ethan.evans@corp.com',      'Sales',             'Inside Sales Rep',       58000.00, '2023-01-09'),
  ('Fiona Turner',      'fiona.turner@corp.com',     'Customer Support',  'CS Manager',             63000.00, '2020-08-03'),
  ('George Parker',     'george.parker@corp.com',    'Engineering',       'Platform Engineer',      96000.00, '2018-11-15'),
  ('Hannah Collins',    'hannah.collins@corp.com',   'Human Resources',   'HR Manager',             75000.00, '2019-06-10'),
  ('Ivan Stewart',      'ivan.stewart@corp.com',     'Product',           'Technical PM',           99000.00, '2020-01-22'),
  ('Julia Sanchez',     'julia.sanchez@corp.com',    'Marketing',         'SEO Specialist',         60000.00, '2022-04-07'),
  ('Kevin Morris',      'kevin.morris@corp.com',     'Finance',           'Budget Analyst',         66000.00, '2021-11-18'),
  ('Laura Rogers',      'laura.rogers@corp.com',     'Data & Analytics',  'Data Engineer',          89000.00, '2020-04-25'),
  ('Michael Reed',      'michael.reed@corp.com',     'Engineering',       'CTO',                    165000.00,'2015-06-01'),
  ('Nancy Cook',        'nancy.cook@corp.com',       'Customer Support',  'Training Specialist',    50000.00, '2023-03-20');

-- -----------------------------------------------------------
-- USERS  (30 rows)
-- -----------------------------------------------------------
INSERT INTO users (full_name, email, country, total_spent, loyalty_tier) VALUES
  ('Sophie Turner',     'sophie.t@mail.com',     'US', 12450.00, 'GOLD'),
  ('Jack Carter',       'jack.c@mail.com',        'UK',  3200.00, 'SILVER'),
  ('Amara Diallo',      'amara.d@mail.com',       'FR',  8750.00, 'GOLD'),
  ('Raj Kapoor',        'raj.k@mail.com',         'IN', 25600.00, 'PLATINUM'),
  ('Emily Zhang',       'emily.z@mail.com',       'US',   980.00, 'BRONZE'),
  ('Marcus Stone',      'marcus.s@mail.com',      'US',  4300.00, 'SILVER'),
  ('Fatima Al-Hassan',  'fatima.h@mail.com',      'AE', 18900.00, 'PLATINUM'),
  ('Diego Reyes',       'diego.r@mail.com',       'MX',  2100.00, 'SILVER'),
  ('Anna Novak',        'anna.n@mail.com',        'PL',   550.00, 'BRONZE'),
  ('Chen Wei',          'chen.w@mail.com',        'CN', 32100.00, 'PLATINUM'),
  ('Isabella Russo',    'isabella.r@mail.com',    'IT',  7800.00, 'GOLD'),
  ('Luca Ferrari',      'luca.f@mail.com',        'IT',  1650.00, 'SILVER'),
  ('Priya Sharma',      'priya.s@mail.com',       'IN',  9900.00, 'GOLD'),
  ('Tom Nguyen',        'tom.n@mail.com',         'US',   320.00, 'BRONZE'),
  ('Maria Garcia',      'maria.g@mail.com',       'ES',  5600.00, 'SILVER'),
  ('Oliver Brown',      'oliver.b@mail.com',      'AU', 14200.00, 'GOLD'),
  ('Yuki Tanaka',       'yuki.t@mail.com',        'JP', 22400.00, 'PLATINUM'),
  ('Sara Ahmed',        'sara.a@mail.com',        'EG',  1100.00, 'BRONZE'),
  ('Chris Evans',       'chris.e@mail.com',       'US',  6700.00, 'SILVER'),
  ('Natasha Ivanova',   'natasha.i@mail.com',     'RU',  3900.00, 'SILVER'),
  ('Ben Thompson',      'ben.th@mail.com',        'US', 11300.00, 'GOLD'),
  ('Mei Liu',           'mei.l@mail.com',         'CN',  4100.00, 'SILVER'),
  ('Patrick Murphy',    'patrick.m@mail.com',     'IE',  2800.00, 'SILVER'),
  ('Zara Khan',         'zara.k@mail.com',        'PK',   700.00, 'BRONZE'),
  ('Henri Dumont',      'henri.d@mail.com',       'FR',  9200.00, 'GOLD'),
  ('Kim Soo-Jin',       'kim.sj@mail.com',        'KR', 16700.00, 'PLATINUM'),
  ('Lucas Oliveira',    'lucas.o@mail.com',       'BR',  3400.00, 'SILVER'),
  ('Nina Kowalski',     'nina.k@mail.com',        'PL',   890.00, 'BRONZE'),
  ('Max Schneider',     'max.s@mail.com',         'DE',  7300.00, 'GOLD'),
  ('Aisha Mwangi',      'aisha.m@mail.com',       'KE',  1950.00, 'SILVER');

-- -----------------------------------------------------------
-- PRODUCTS  (25 rows)
-- -----------------------------------------------------------
INSERT INTO products (product_name, category, unit_price, stock_qty, reorder_level) VALUES
  ('MacBook Pro 14"',          'Electronics',   1999.99,  45,  5),
  ('iPhone 15 Pro',            'Electronics',   1199.00,  80, 10),
  ('Sony WH-1000XM5 Headphones','Electronics',   349.99, 120, 20),
  ('Samsung 4K Monitor 27"',   'Electronics',    599.00,  60,  8),
  ('Logitech MX Master 3S',    'Electronics',     99.99, 200, 30),
  ('Ergonomic Office Chair',   'Furniture',      449.00,  35,  5),
  ('Standing Desk 60"',        'Furniture',      799.00,  20,  3),
  ('Bookshelf 5-Tier',         'Furniture',      189.99,  50, 10),
  ('Wireless Charging Pad',    'Accessories',     39.99, 350, 50),
  ('USB-C Hub 7-in-1',         'Accessories',     59.99, 280, 40),
  ('Python Crash Course Book', 'Books',           39.99, 150, 25),
  ('Clean Code Book',          'Books',           45.00, 130, 20),
  ('Mechanical Keyboard TKL',  'Electronics',    129.99, 175, 25),
  ('Webcam 4K 60fps',          'Electronics',    199.99,  90, 15),
  ('LED Desk Lamp',            'Accessories',     49.99, 220, 35),
  ('Noise Cancelling Earbuds', 'Electronics',    249.00, 110, 20),
  ('Smart Watch Series 9',     'Wearables',      399.00,  65, 10),
  ('Fitness Tracker Band',     'Wearables',       99.00, 160, 25),
  ('Portable SSD 1TB',         'Electronics',    109.99, 200, 30),
  ('Drawing Tablet A5',        'Electronics',    199.99,  75, 12),
  ('Coffee Maker Pro',         'Appliances',     149.99,  95, 15),
  ('Air Purifier HEPA',        'Appliances',     299.00,  45,  8),
  ('Yoga Mat Premium',         'Sports',          59.99, 300, 50),
  ('Resistance Bands Set',     'Sports',          24.99, 400, 60),
  ('Whey Protein Powder 2kg',  'Health',          59.99, 180, 30);

-- -----------------------------------------------------------
-- ORDERS  (50 rows)
-- -----------------------------------------------------------
INSERT INTO orders (user_id, total_amount, status, order_date, shipped_date) VALUES
  (1,  1999.99, 'DELIVERED',   '2024-01-05 10:23:00', '2024-01-07 08:00:00'),
  (2,   349.99, 'DELIVERED',   '2024-01-08 14:15:00', '2024-01-10 09:00:00'),
  (3,   799.00, 'SHIPPED',     '2024-01-12 09:05:00', '2024-01-14 11:00:00'),
  (4,  1199.00, 'DELIVERED',   '2024-01-15 16:40:00', '2024-01-17 10:00:00'),
  (5,    59.99, 'CANCELLED',   '2024-01-18 11:30:00', NULL),
  (6,   449.00, 'DELIVERED',   '2024-01-20 13:55:00', '2024-01-22 09:30:00'),
  (7,   599.00, 'PROCESSING',  '2024-01-22 08:10:00', NULL),
  (8,   199.99, 'DELIVERED',   '2024-01-25 17:20:00', '2024-01-27 12:00:00'),
  (9,    99.99, 'PENDING',     '2024-01-28 10:00:00', NULL),
  (10, 2599.99, 'DELIVERED',   '2024-02-01 09:45:00', '2024-02-03 08:00:00'),
  (11,  399.00, 'DELIVERED',   '2024-02-03 14:30:00', '2024-02-05 11:00:00'),
  (12,   45.00, 'DELIVERED',   '2024-02-06 11:10:00', '2024-02-08 09:00:00'),
  (13, 1199.00, 'SHIPPED',     '2024-02-10 15:50:00', '2024-02-12 10:00:00'),
  (14,   39.99, 'DELIVERED',   '2024-02-14 12:05:00', '2024-02-16 14:00:00'),
  (15,  249.00, 'DELIVERED',   '2024-02-18 16:25:00', '2024-02-20 11:30:00'),
  (16,  799.00, 'PROCESSING',  '2024-02-22 09:35:00', NULL),
  (17, 1999.99, 'DELIVERED',   '2024-02-25 10:40:00', '2024-02-27 09:00:00'),
  (18,  129.99, 'DELIVERED',   '2024-03-01 13:15:00', '2024-03-03 10:00:00'),
  (19,  599.00, 'SHIPPED',     '2024-03-05 08:50:00', '2024-03-07 11:00:00'),
  (20,   99.00, 'DELIVERED',   '2024-03-08 14:20:00', '2024-03-10 09:30:00'),
  (1,   349.99, 'DELIVERED',   '2024-03-12 11:00:00', '2024-03-14 10:00:00'),
  (4,  2199.99, 'DELIVERED',   '2024-03-15 16:05:00', '2024-03-17 08:00:00'),
  (7,   449.00, 'CANCELLED',   '2024-03-18 09:30:00', NULL),
  (10,  399.00, 'DELIVERED',   '2024-03-22 14:45:00', '2024-03-24 11:00:00'),
  (13,  299.00, 'PENDING',     '2024-03-26 10:10:00', NULL),
  (17, 1199.00, 'DELIVERED',   '2024-04-01 08:25:00', '2024-04-03 09:00:00'),
  (21,  149.99, 'DELIVERED',   '2024-04-04 15:30:00', '2024-04-06 12:00:00'),
  (22,   59.99, 'DELIVERED',   '2024-04-07 11:20:00', '2024-04-09 10:00:00'),
  (23,  199.99, 'SHIPPED',     '2024-04-10 13:55:00', '2024-04-12 11:00:00'),
  (24,   24.99, 'DELIVERED',   '2024-04-13 09:10:00', '2024-04-15 09:30:00'),
  (25,  799.00, 'DELIVERED',   '2024-04-16 16:40:00', '2024-04-18 10:00:00'),
  (26, 1599.99, 'PROCESSING',  '2024-04-20 10:15:00', NULL),
  (27,  109.99, 'DELIVERED',   '2024-04-23 14:05:00', '2024-04-25 11:00:00'),
  (28,   49.99, 'DELIVERED',   '2024-04-26 12:30:00', '2024-04-28 09:00:00'),
  (29,  299.00, 'CANCELLED',   '2024-05-02 09:50:00', NULL),
  (30,  449.00, 'DELIVERED',   '2024-05-06 15:20:00', '2024-05-08 10:00:00'),
  (2,   599.00, 'DELIVERED',   '2024-05-10 11:35:00', '2024-05-12 09:30:00'),
  (5,  1999.99, 'SHIPPED',     '2024-05-14 08:45:00', '2024-05-16 11:00:00'),
  (8,   249.00, 'DELIVERED',   '2024-05-18 14:10:00', '2024-05-20 10:00:00'),
  (11,  399.00, 'PENDING',     '2024-05-22 10:25:00', NULL),
  (14,   99.99, 'DELIVERED',   '2024-05-26 16:55:00', '2024-05-28 09:00:00'),
  (18,  149.99, 'DELIVERED',   '2024-06-01 09:15:00', '2024-06-03 11:00:00'),
  (20, 2999.99, 'DELIVERED',   '2024-06-05 13:40:00', '2024-06-07 10:00:00'),
  (3,   199.99, 'DELIVERED',   '2024-06-09 11:50:00', '2024-06-11 09:30:00'),
  (9,   449.00, 'PROCESSING',  '2024-06-12 14:30:00', NULL),
  (15, 1199.00, 'DELIVERED',   '2024-06-16 08:05:00', '2024-06-18 10:00:00'),
  (19,   59.99, 'DELIVERED',   '2024-06-20 15:45:00', '2024-06-22 09:00:00'),
  (23,  799.00, 'SHIPPED',     '2024-06-24 10:20:00', '2024-06-26 11:30:00'),
  (27,  399.00, 'DELIVERED',   '2024-06-28 13:35:00', '2024-06-30 09:00:00'),
  (29,  249.00, 'DELIVERED',   '2024-07-02 11:00:00', '2024-07-04 10:00:00');

-- -----------------------------------------------------------
-- SEED OPERATIONS TABLE  (examples covering every operation type)
-- -----------------------------------------------------------
INSERT INTO operations
  (operation_type, target_table, target_column, source_column,
   operation_name, op_value, condition_clause, status)
VALUES
  -- Aggregation examples
  ('AGGREGATE', 'employees', 'salary',       NULL, 'AVG',      NULL, NULL,                              'PENDING'),
  ('AGGREGATE', 'employees', 'salary',       NULL, 'SUM',      NULL, NULL,                              'PENDING'),
  ('AGGREGATE', 'employees', 'salary',       NULL, 'MAX',      NULL, 'department = ''Engineering''',     'PENDING'),
  ('AGGREGATE', 'employees', 'salary',       NULL, 'MIN',      NULL, NULL,                              'PENDING'),
  ('AGGREGATE', 'orders',    'total_amount', NULL, 'COUNT',    NULL, 'status = ''DELIVERED''',           'PENDING'),
  ('AGGREGATE', 'orders',    'total_amount', NULL, 'SUM',      NULL, 'status = ''DELIVERED''',           'PENDING'),

  -- Arithmetic examples (UPDATE-style: column = column OP value)
  ('ARITHMETIC', 'employees', 'salary', 'salary', 'ADD',      '500',    'department = ''Customer Support''', 'PENDING'),
  ('ARITHMETIC', 'employees', 'salary', 'salary', 'MULTIPLY', '1.10',   'department = ''Engineering''',      'PENDING'),
  ('ARITHMETIC', 'products',  'stock_qty', 'stock_qty', 'SUBTRACT', '5', 'category = ''Electronics''',       'PENDING'),
  ('ARITHMETIC', 'users',     'total_spent', 'total_spent', 'ADD', '100', 'loyalty_tier = ''BRONZE''',        'PENDING'),

  -- UPDATE example
  ('UPDATE', 'employees', 'job_title', NULL, 'UPDATE',
   'job_title = ''Principal Engineer''',
   'employee_id = 1',                   'PENDING'),

  ('UPDATE', 'orders', 'status', NULL, 'UPDATE',
   'status = ''SHIPPED''',
   'status = ''PROCESSING'' AND order_date < ''2024-04-01''', 'PENDING'),

  -- DELETE example (safe – has WHERE clause)
  ('DELETE', 'orders', NULL, NULL, 'DELETE',
   NULL,
   'status = ''CANCELLED'' AND order_date < ''2024-04-01''',  'PENDING'),

  -- INSERT example
  ('INSERT', 'employees', NULL, NULL, 'INSERT',
   '(NULL, ''Test Employee'', ''test.emp@corp.com'', ''Engineering'', ''Intern'', 35000.00, ''2024-07-01'', 1, NOW(), NOW())',
   NULL, 'PENDING'),

  -- ALTER example
  ('ALTER', 'employees', NULL, NULL, 'ADD_COLUMN',
   'performance_score TINYINT DEFAULT 0 COMMENT ''Annual review score 0-10''',
   NULL, 'PENDING');
