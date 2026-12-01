CREATE SCHEMA IF NOT EXISTS gold;

DROP TABLE IF EXISTS gold.fact_orderdetails, gold.dim_products, gold.dim_categories,
                     gold.dim_suppliers, gold.dim_customers, gold.dim_employees,
                     gold.dim_shippers, gold.dim_date CASCADE;

CREATE TABLE gold.dim_categories (
    category_key   INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    category_id    INTEGER NOT NULL UNIQUE,
    category_name  VARCHAR(50) NOT NULL,
    description    TEXT
);

CREATE TABLE gold.dim_suppliers (
    supplier_key   INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    supplier_id    INTEGER NOT NULL UNIQUE,
    supplier_name  VARCHAR(100) NOT NULL,
    contact_name   VARCHAR(100),
    address        VARCHAR(200),
    city           VARCHAR(50),
    postal_code    VARCHAR(20),
    country        VARCHAR(50),
    phone          VARCHAR(30)
);

CREATE TABLE gold.dim_products (
    product_key    INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_id     INTEGER NOT NULL UNIQUE,
    product_name   VARCHAR(100) NOT NULL,
    unit           VARCHAR(50),
    price          NUMERIC(10,2),
    category_key   INTEGER REFERENCES gold.dim_categories(category_key),
    supplier_key   INTEGER REFERENCES gold.dim_suppliers(supplier_key)
);

CREATE TABLE gold.dim_customers (
    customer_key   INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id    INTEGER NOT NULL UNIQUE,
    customer_name  VARCHAR(100) NOT NULL,
    contact_name   VARCHAR(100),
    address        VARCHAR(200),
    city           VARCHAR(50),
    postal_code    VARCHAR(20),
    country        VARCHAR(50)
);

CREATE TABLE gold.dim_employees (
    employee_key   INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    employee_id    INTEGER NOT NULL UNIQUE,
    first_name     VARCHAR(50) NOT NULL,
    last_name      VARCHAR(50) NOT NULL,
    full_name      VARCHAR(101) NOT NULL,
    birth_date     DATE
);

CREATE TABLE gold.dim_shippers (
    shipper_key    INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    shipper_id     INTEGER NOT NULL UNIQUE,
    shipper_name   VARCHAR(100) NOT NULL,
    phone          VARCHAR(30)
);

CREATE TABLE gold.dim_date (
    date_key       INTEGER PRIMARY KEY,
    full_date      DATE     NOT NULL UNIQUE,
    year           SMALLINT NOT NULL,
    quarter        SMALLINT NOT NULL,
    month          SMALLINT NOT NULL,
    month_name     VARCHAR(10) NOT NULL,
    week           SMALLINT NOT NULL,
    day            SMALLINT NOT NULL,
    day_of_week    SMALLINT NOT NULL,
    day_name       VARCHAR(10) NOT NULL,
    is_weekend     BOOLEAN  NOT NULL
);

CREATE TABLE gold.fact_orderdetails (
    order_detail_id INTEGER PRIMARY KEY,
    order_id        INTEGER NOT NULL,
    date_key        INTEGER NOT NULL REFERENCES gold.dim_date(date_key),
    customer_key    INTEGER NOT NULL REFERENCES gold.dim_customers(customer_key),
    employee_key    INTEGER NOT NULL REFERENCES gold.dim_employees(employee_key),
    shipper_key     INTEGER NOT NULL REFERENCES gold.dim_shippers(shipper_key),
    product_key     INTEGER NOT NULL REFERENCES gold.dim_products(product_key),
    quantity        INTEGER NOT NULL,
    unit_price      NUMERIC(10,2) NOT NULL,
    total_price     NUMERIC(12,2) NOT NULL
);

INSERT INTO gold.dim_categories (category_id, category_name, description)
SELECT category_id, category_name, description
FROM   silver.stg_categories
ORDER  BY category_id;

INSERT INTO gold.dim_suppliers (supplier_id, supplier_name, contact_name, address, city, postal_code, country, phone)
SELECT supplier_id, supplier_name, contact_name, address, city, postal_code, country, phone
FROM   silver.stg_suppliers
ORDER  BY supplier_id;

INSERT INTO gold.dim_products (product_id, product_name, unit, price, category_key, supplier_key)
SELECT p.product_id, p.product_name, p.unit, p.price, c.category_key, s.supplier_key
FROM   silver.stg_products p
LEFT   JOIN gold.dim_categories c ON c.category_id = p.category_id
LEFT   JOIN gold.dim_suppliers  s ON s.supplier_id = p.supplier_id
ORDER  BY p.product_id;

INSERT INTO gold.dim_customers (customer_id, customer_name, contact_name, address, city, postal_code, country)
SELECT customer_id, customer_name, contact_name, address, city, postal_code, country
FROM   silver.stg_customers
ORDER  BY customer_id;

INSERT INTO gold.dim_employees (employee_id, first_name, last_name, full_name, birth_date)
SELECT employee_id, first_name, last_name, full_name, birth_date
FROM   silver.stg_employees
ORDER  BY employee_id;

INSERT INTO gold.dim_shippers (shipper_id, shipper_name, phone)
SELECT shipper_id, shipper_name, phone
FROM   silver.stg_shippers
ORDER  BY shipper_id;

INSERT INTO gold.dim_date (date_key, full_date, year, quarter, month, month_name, week, day, day_of_week, day_name, is_weekend)
SELECT to_char(d, 'YYYYMMDD')::int,
       d::date,
       extract(year    FROM d),
       extract(quarter FROM d),
       extract(month   FROM d),
       trim(to_char(d, 'Month')),
       extract(week    FROM d),
       extract(day     FROM d),
       extract(isodow  FROM d),
       trim(to_char(d, 'Day')),
       extract(isodow  FROM d) IN (6, 7)
FROM   generate_series(
           (SELECT min(order_date) FROM silver.stg_orders),
           (SELECT max(order_date) FROM silver.stg_orders),
           interval '1 day'
       ) AS d;

INSERT INTO gold.fact_orderdetails (order_detail_id, order_id, date_key, customer_key, employee_key,
                                    shipper_key, product_key, quantity, unit_price, total_price)
SELECT od.order_detail_id,
       od.order_id,
       to_char(o.order_date, 'YYYYMMDD')::int,
       dc.customer_key,
       de.employee_key,
       ds.shipper_key,
       dp.product_key,
       od.quantity,
       dp.price,
       od.quantity * dp.price
FROM   silver.stg_orderdetails od
JOIN   silver.stg_orders       o  ON o.order_id     = od.order_id
JOIN   gold.dim_customers      dc ON dc.customer_id = o.customer_id
JOIN   gold.dim_employees      de ON de.employee_id = o.employee_id
JOIN   gold.dim_shippers       ds ON ds.shipper_id  = o.shipper_id
JOIN   gold.dim_products       dp ON dp.product_id  = od.product_id;

CREATE INDEX ON gold.fact_orderdetails (date_key);
CREATE INDEX ON gold.fact_orderdetails (customer_key);
CREATE INDEX ON gold.fact_orderdetails (employee_key);
CREATE INDEX ON gold.fact_orderdetails (shipper_key);
CREATE INDEX ON gold.fact_orderdetails (product_key);
