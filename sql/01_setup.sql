-- ============================================================
-- PROJECT: E-commerce Sales and Customer Analysis
-- FILE: 01_setup.sql
-- PURPOSE: Create database, table, and load raw data
-- ============================================================

CREATE DATABASE IF NOT EXISTS ecommerce_sales_analysis;
USE ecommerce_sales_analysis;

-- Raw flat table matching the Online Retail dataset structure
CREATE TABLE online_retail (
    InvoiceNo    VARCHAR(20),
    StockCode    VARCHAR(20),
    Description  VARCHAR(255),
    Quantity     INT,
    InvoiceDate  DATETIME,
    UnitPrice    DECIMAL(10,2),
    CustomerID   INT,
    Country      VARCHAR(100)
);

-- Check where MySQL expects import files (run this, note the path)
SHOW VARIABLES LIKE 'secure_file_priv';

-- Load the CSV (place online_retail.csv in the secure_file_priv folder first,
-- e.g. C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/online_retail.csv)
--
-- NOTE: two real-world data issues had to be handled during import:
--   1. InvoiceDate in the source file is UK-style 'DD-MM-YYYY HH:MM',
--      which MySQL's DATETIME type can't parse automatically -> load it
--      into a variable and convert with STR_TO_DATE().
--   2. CustomerID is blank ('') for guest-checkout rows, which breaks an
--      INT column -> load it into a variable and convert blanks to true
--      NULL with NULLIF().
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/online_retail.csv'
INTO TABLE online_retail
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(InvoiceNo, StockCode, Description, Quantity, @InvoiceDate, UnitPrice, @CustomerID, Country)
SET
    InvoiceDate = STR_TO_DATE(@InvoiceDate, '%d-%m-%Y %H:%i'),
    CustomerID  = NULLIF(@CustomerID, '');

-- Sanity check: row count should match your source file (541,909 for the full dataset)
SELECT COUNT(*) AS total_rows FROM online_retail;

-- Quick look at the data
SELECT * FROM online_retail LIMIT 10;

-- Basic data quality checks (good practice, always run these first)
SELECT COUNT(*) AS missing_customer_id
FROM online_retail
WHERE CustomerID IS NULL;                 -- ~135,080 guest-checkout rows expected

SELECT COUNT(*) AS cancelled_orders
FROM online_retail
WHERE InvoiceNo LIKE 'C%';

SELECT COUNT(*) AS negative_or_zero_qty
FROM online_retail
WHERE Quantity <= 0;

SELECT COUNT(*) AS negative_unit_price
FROM online_retail
WHERE UnitPrice < 0;
