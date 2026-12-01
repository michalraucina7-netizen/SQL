CREATE DATABASE northwind_elt;

\connect northwind_elt

CREATE SCHEMA IF NOT EXISTS bronze;

DROP TABLE IF EXISTS bronze.categories, bronze.suppliers, bronze.products, bronze.shippers,
                     bronze.customers, bronze.employees, bronze.orders, bronze.orderdetails CASCADE;

CREATE TABLE bronze.categories (
    categoryid    INTEGER,
    categoryname  VARCHAR(50),
    description   TEXT,
    _source_file  TEXT        DEFAULT 'categories.csv',
    _loaded_at    TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE bronze.suppliers (
    supplierid    INTEGER,
    suppliername  VARCHAR(100),
    contactname   VARCHAR(100),
    address       VARCHAR(200),
    city          VARCHAR(50),
    postalcode    VARCHAR(20),
    country       VARCHAR(50),
    phone         VARCHAR(30),
    _source_file  TEXT        DEFAULT 'suppliers.csv',
    _loaded_at    TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE bronze.products (
    productid     INTEGER,
    productname   VARCHAR(100),
    supplierid    INTEGER,
    categoryid    INTEGER,
    unit          VARCHAR(50),
    price         NUMERIC(10,2),
    _source_file  TEXT        DEFAULT 'products.csv',
    _loaded_at    TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE bronze.shippers (
    shipperid     INTEGER,
    shippername   VARCHAR(100),
    phone         VARCHAR(30),
    _source_file  TEXT        DEFAULT 'shippers.csv',
    _loaded_at    TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE bronze.customers (
    customerid    INTEGER,
    customername  VARCHAR(100),
    contactname   VARCHAR(100),
    address       VARCHAR(200),
    city          VARCHAR(50),
    postalcode    VARCHAR(20),
    country       VARCHAR(50),
    _source_file  TEXT        DEFAULT 'customers.csv',
    _loaded_at    TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE bronze.employees (
    employeeid    INTEGER,
    lastname      VARCHAR(50),
    firstname     VARCHAR(50),
    birthdate     TIMESTAMP,
    photo         VARCHAR(100),
    notes         TEXT,
    _source_file  TEXT        DEFAULT 'employees.csv',
    _loaded_at    TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE bronze.orders (
    orderid       INTEGER,
    customerid    INTEGER,
    employeeid    INTEGER,
    orderdate     TIMESTAMP,
    shipperid     INTEGER,
    _source_file  TEXT        DEFAULT 'orders.csv',
    _loaded_at    TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE bronze.orderdetails (
    orderdetailid INTEGER,
    orderid       INTEGER,
    productid     INTEGER,
    quantity      INTEGER,
    _source_file  TEXT        DEFAULT 'orderdetails.csv',
    _loaded_at    TIMESTAMPTZ DEFAULT now()
);

COPY bronze.categories   (categoryid, categoryname, description)
FROM 'C:/northwind/categories.csv'   WITH (FORMAT csv, HEADER true, DELIMITER ';', ENCODING 'UTF8');

COPY bronze.suppliers    (supplierid, suppliername, contactname, address, city, postalcode, country, phone)
FROM 'C:/northwind/suppliers.csv'    WITH (FORMAT csv, HEADER true, DELIMITER ';', ENCODING 'UTF8');

COPY bronze.products     (productid, productname, supplierid, categoryid, unit, price)
FROM 'C:/northwind/products.csv'     WITH (FORMAT csv, HEADER true, DELIMITER ';', ENCODING 'UTF8');

COPY bronze.shippers     (shipperid, shippername, phone)
FROM 'C:/northwind/shippers.csv'     WITH (FORMAT csv, HEADER true, DELIMITER ';', ENCODING 'UTF8');

COPY bronze.customers    (customerid, customername, contactname, address, city, postalcode, country)
FROM 'C:/northwind/customers.csv'    WITH (FORMAT csv, HEADER true, DELIMITER ';', ENCODING 'UTF8');

COPY bronze.employees    (employeeid, lastname, firstname, birthdate, photo, notes)
FROM 'C:/northwind/employees.csv'    WITH (FORMAT csv, HEADER true, DELIMITER ';', ENCODING 'UTF8');

COPY bronze.orders       (orderid, customerid, employeeid, orderdate, shipperid)
FROM 'C:/northwind/orders.csv'       WITH (FORMAT csv, HEADER true, DELIMITER ';', ENCODING 'UTF8');

COPY bronze.orderdetails (orderdetailid, orderid, productid, quantity)
FROM 'C:/northwind/orderdetails.csv' WITH (FORMAT csv, HEADER true, DELIMITER ';', ENCODING 'UTF8');
