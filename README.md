# E-commerce Sales and Customer Analysis (SQL)

A SQL portfolio project analyzing the classic **Online Retail** dataset using MySQL. The project takes a single messy flat file, normalizes it into a proper relational structure, and answers realistic business questions using joins, aggregation, subqueries, and window functions.

## Tech Skills

![MySQL](https://img.shields.io/badge/MySQL-4479A1?style=for-the-badge&logo=mysql&logoColor=white)
![SQL](https://img.shields.io/badge/SQL-CC2927?style=for-the-badge&logo=microsoftsqlserver&logoColor=white)
![Data Cleaning](https://img.shields.io/badge/Data%20Cleaning-4B8BBE?style=for-the-badge)
![Data Modeling](https://img.shields.io/badge/Data%20Modeling-FF6F61?style=for-the-badge)
![Window Functions](https://img.shields.io/badge/Window%20Functions-2E8B57?style=for-the-badge)
![Query Optimization](https://img.shields.io/badge/Query%20Optimization-8A2BE2?style=for-the-badge)

## Dataset

Online Retail dataset, transactional data for a UK based online retailer, containing invoice level records of products, quantities, prices, customers, and countries.

Columns: `InvoiceNo`, `StockCode`, `Description`, `Quantity`, `InvoiceDate`, `UnitPrice`, `CustomerID`, `Country`

## Tools

- MySQL 8 (Command Line Client)
- `LOAD DATA INFILE` for bulk import

## Project Structure

| File | Purpose |
|---|---|
| `01_setup.sql` | Creates the database, raw table, loads the CSV, basic data quality checks |
| `02_normalize.sql` | Builds `customers` and `products` dimension tables out of the flat file |
| `03_analysis.sql` | Core analysis: joins, group by aggregates, subqueries, window functions |
| `notes.md` | Full concept explanations, reasoning behind every design decision, and interview preparation for this project |

## What This Project Demonstrates

- **Data cleaning and normalization**, turning one flat CSV into a relational schema (`customers`, `products`, `online_retail` as the fact table)
- **Joins**, combining the fact table with dimension tables for readable, labeled output
- **Group by and aggregates**, total revenue and order counts per customer and per product
- **Subqueries**, finding customers who spend above the average customer
- **Window functions**, `RANK()`, `DENSE_RANK()`, `NTILE()`, and running totals via `SUM() OVER()`, used to rank customers within their country, find top products per country, segment customers into spend quartiles, and track cumulative monthly revenue
- **Date logic**, first and last purchase dates and recency (days since last purchase) per customer
- **Debugging a real consistency bug**, an early version of the country ranking query pulled country from the wrong table, which was caught and fixed, full story in `notes.md`

## How to Run

1. Run `01_setup.sql` in MySQL Command Line Client, this creates the database, the table, and imports the data, see the note below on file placement
2. Run `02_normalize.sql` to build the `customers` and `products` tables
3. Run `03_analysis.sql` to execute the analysis queries

**Note on data import:** `LOAD DATA INFILE` requires the CSV to be placed inside MySQL's `secure_file_priv` directory. Run `SHOW VARIABLES LIKE 'secure_file_priv';` to find that path on your machine, place `online_retail.csv` there, and use the full path in the `LOAD DATA INFILE` statement, not just the filename, a relative path will fail.

Two real data quality issues had to be handled during import, both already fixed in `01_setup.sql`:

- **Date format mismatch**, the source CSV stores dates as UK style `DD-MM-YYYY HH:MM`, which MySQL's `DATETIME` type cannot parse directly. Fixed with `STR_TO_DATE(@InvoiceDate, '%d-%m-%Y %H:%i')`.
- **Blank CustomerID values**, guest checkout rows have an empty string instead of a number, which breaks an `INT` column. Fixed with `NULLIF(@CustomerID, '')` so blanks become proper `NULL`s.

## Key Findings

- Revenue grew across the dataset's roughly thirteen month window, December 2010 through part of December 2011, reaching a cumulative running total of 10,644,560.42. November 2011 stands out sharply as the strongest single month at 1,509,496.33, more than double most earlier months, consistent with pre holiday season buying.
- The highest revenue line item in the raw product ranking is DOTCOM POSTAGE, a shipping charge rather than a genuine product, along with POST and M (Manual) also appearing in the top twenty. Filtering those out, the strongest actual products by revenue are WHITE HANGING HEART T-LIGHT HOLDER, PARTY BUNTING, REGENCY CAKESTAND 3 TIER, and PAPER CRAFT LITTLE BIRDIE.
- The same handful of top products repeatedly appear as the best seller across many different countries when ranked individually per country, suggesting demand for these items is broad rather than concentrated in one region.
- Grouping revenue by customer and country together returned 8 more rows than grouping by customer alone, confirmed evidence of the multi country customer quirk documented and corrected in `notes.md`, a small number of CustomerIDs genuinely have more than one country recorded across their order history.

## Author

Pusplata Singh
[LinkedIn](https://linkedin.com/in/pusplatasingh) | [GitHub](https://github.com/pusplatasingh)
