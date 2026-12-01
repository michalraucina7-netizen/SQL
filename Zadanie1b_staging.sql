CREATE SCHEMA IF NOT EXISTS silver;

DROP VIEW IF EXISTS silver.stg_orderdetails, silver.stg_orders, silver.stg_employees,
                    silver.stg_customers, silver.stg_shippers, silver.stg_products,
                    silver.stg_suppliers, silver.stg_categories CASCADE;

CREATE VIEW silver.stg_categories AS
SELECT DISTINCT ON (categoryid)
       categoryid                              AS category_id,
       trim(categoryname)                      AS category_name,
       NULLIF(trim(description), '')           AS description
FROM   bronze.categories
WHERE  categoryid IS NOT NULL
ORDER  BY categoryid, _loaded_at DESC;

CREATE VIEW silver.stg_suppliers AS
SELECT DISTINCT ON (supplierid)
       supplierid                                          AS supplier_id,
       replace(trim(suppliername), '''''', '''')           AS supplier_name,
       NULLIF(trim(contactname), '')                       AS contact_name,
       NULLIF(trim(address), '')                           AS address,
       CASE trim(city) WHEN 'Londona' THEN 'London' ELSE NULLIF(trim(city), '') END AS city,
       NULLIF(trim(postalcode), '')                        AS postal_code,
       NULLIF(trim(country), '')                           AS country,
       NULLIF(trim(phone), '')                             AS phone
FROM   bronze.suppliers
WHERE  supplierid IS NOT NULL
ORDER  BY supplierid, _loaded_at DESC;

CREATE VIEW silver.stg_products AS
SELECT DISTINCT ON (productid)
       productid                               AS product_id,
       trim(productname)                       AS product_name,
       supplierid                              AS supplier_id,
       categoryid                              AS category_id,
       NULLIF(trim(unit), '')                  AS unit,
       price
FROM   bronze.products
WHERE  productid IS NOT NULL
  AND  (price IS NULL OR price >= 0)
ORDER  BY productid, _loaded_at DESC;

CREATE VIEW silver.stg_shippers AS
SELECT DISTINCT ON (shipperid)
       shipperid                               AS shipper_id,
       trim(shippername)                       AS shipper_name,
       NULLIF(trim(phone), '')                 AS phone
FROM   bronze.shippers
WHERE  shipperid IS NOT NULL
ORDER  BY shipperid, _loaded_at DESC;

CREATE VIEW silver.stg_customers AS
SELECT DISTINCT ON (customerid)
       customerid                                          AS customer_id,
       replace(trim(customername), '''''', '''')           AS customer_name,
       NULLIF(trim(contactname), '')                       AS contact_name,
       replace(NULLIF(trim(address), ''), '''''', '''')    AS address,
       NULLIF(trim(city), '')                              AS city,
       NULLIF(trim(postalcode), '')                        AS postal_code,
       NULLIF(trim(country), '')                           AS country
FROM   bronze.customers
WHERE  customerid IS NOT NULL
ORDER  BY customerid, _loaded_at DESC;

CREATE VIEW silver.stg_employees AS
SELECT DISTINCT ON (employeeid)
       employeeid                              AS employee_id,
       trim(firstname)                         AS first_name,
       trim(lastname)                          AS last_name,
       trim(firstname) || ' ' || trim(lastname) AS full_name,
       birthdate::date                         AS birth_date,
       NULLIF(trim(photo), '')                 AS photo,
       NULLIF(trim(notes), '')                 AS notes
FROM   bronze.employees
WHERE  employeeid IS NOT NULL
ORDER  BY employeeid, _loaded_at DESC;

CREATE VIEW silver.stg_orders AS
SELECT DISTINCT ON (orderid)
       orderid                                 AS order_id,
       customerid                              AS customer_id,
       employeeid                              AS employee_id,
       orderdate::date                         AS order_date,
       shipperid                               AS shipper_id
FROM   bronze.orders
WHERE  orderid IS NOT NULL
ORDER  BY orderid, _loaded_at DESC;

CREATE VIEW silver.stg_orderdetails AS
SELECT DISTINCT ON (orderdetailid)
       orderdetailid                           AS order_detail_id,
       orderid                                 AS order_id,
       productid                               AS product_id,
       quantity
FROM   bronze.orderdetails
WHERE  orderdetailid IS NOT NULL
  AND  quantity > 0
ORDER  BY orderdetailid, _loaded_at DESC;
