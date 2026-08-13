-- ============================================================
-- PROJECT: E-commerce Sales and Customer Analysis
-- FILE: 02_normalize.sql
-- PURPOSE: The Online Retail dataset ships as ONE flat file.
--          Real relational data has separate customer / product
--          tables, so we build those here. This is also exactly
--          the kind of "clean up messy source data into a proper
--          schema" task a Data Analyst does in month one.
-- ============================================================

USE ecommerce_sales_analysis;

-- --------------------------------------------
-- CUSTOMERS table: one row per customer
-- (a customer can appear on many invoice rows,
--  so we take their first-seen Country)
-- --------------------------------------------
DROP TABLE IF EXISTS customers;

CREATE TABLE customers AS
SELECT CustomerID, Country
FROM (
    SELECT
        CustomerID,
        Country,
        ROW_NUMBER() OVER (PARTITION BY CustomerID ORDER BY InvoiceDate) AS rn
    FROM online_retail
    WHERE CustomerID IS NOT NULL
) ranked
WHERE rn = 1;

ALTER TABLE customers ADD PRIMARY KEY (CustomerID);

-- --------------------------------------------
-- PRODUCTS table: one row per StockCode
-- (descriptions occasionally vary slightly for
--  the same StockCode in the raw file, so we
--  again take the first-seen version)
-- --------------------------------------------
DROP TABLE IF EXISTS products;

CREATE TABLE products AS
SELECT StockCode, Description
FROM (
    SELECT
        StockCode,
        Description,
        ROW_NUMBER() OVER (PARTITION BY StockCode ORDER BY InvoiceDate) AS rn
    FROM online_retail
    WHERE StockCode IS NOT NULL AND Description IS NOT NULL
) ranked
WHERE rn = 1;

ALTER TABLE products ADD PRIMARY KEY (StockCode);

-- Sanity checks
SELECT COUNT(*) AS total_customers FROM customers;
SELECT COUNT(*) AS total_products FROM products;
