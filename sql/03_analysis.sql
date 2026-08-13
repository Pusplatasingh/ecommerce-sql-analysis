-- ============================================================
-- PROJECT: E-commerce Sales and Customer Analysis
-- FILE: 03_analysis.sql
-- PURPOSE: Core analysis queries demonstrating:
--          joins, group by + aggregates, subqueries, window functions
-- ============================================================

USE ecommerce_sales_analysis;

-- Note: throughout, we exclude Quantity <= 0 to remove cancellations
-- and returns, since those aren't genuine revenue.


-- ============================================================
-- 1. JOIN + GROUP BY + AGGREGATE
--    Total revenue per customer, with their country
-- ============================================================
SELECT
    c.CustomerID,
    c.Country,
    ROUND(SUM(o.Quantity * o.UnitPrice), 2) AS total_revenue,
    COUNT(DISTINCT o.InvoiceNo) AS total_orders
FROM online_retail o
JOIN customers c ON o.CustomerID = c.CustomerID
WHERE o.Quantity > 0
GROUP BY c.CustomerID, c.Country
ORDER BY total_revenue DESC;


-- ============================================================
-- 2. JOIN + GROUP BY
--    Total revenue per product (with product name from products table)
-- ============================================================
SELECT
    p.StockCode,
    p.Description,
    SUM(o.Quantity) AS total_units_sold,
    ROUND(SUM(o.Quantity * o.UnitPrice), 2) AS total_revenue
FROM online_retail o
JOIN products p ON o.StockCode = p.StockCode
WHERE o.Quantity > 0
GROUP BY p.StockCode, p.Description
ORDER BY total_revenue DESC
LIMIT 20;


-- ============================================================
-- 3. SUBQUERY
--    Customers whose total spend is above the average customer spend
-- ============================================================
SELECT
    CustomerID,
    total_revenue
FROM (
    SELECT
        CustomerID,
        SUM(Quantity * UnitPrice) AS total_revenue
    FROM online_retail
    WHERE CustomerID IS NOT NULL AND Quantity > 0
    GROUP BY CustomerID
) AS customer_totals
WHERE total_revenue > (
    SELECT AVG(total_revenue)
    FROM (
        SELECT SUM(Quantity * UnitPrice) AS total_revenue
        FROM online_retail
        WHERE CustomerID IS NOT NULL AND Quantity > 0
        GROUP BY CustomerID
    ) AS all_customer_totals
)
ORDER BY total_revenue DESC;


-- ============================================================
-- 4. WINDOW FUNCTION - RANK()
--    Rank customers by revenue WITHIN each country
-- ============================================================
WITH customer_revenue AS (
    SELECT
        CustomerID,
        Country,
        SUM(Quantity * UnitPrice) AS total_revenue
    FROM online_retail
    WHERE CustomerID IS NOT NULL AND Quantity > 0
    GROUP BY CustomerID, Country
)
SELECT
    CustomerID,
    Country,
    ROUND(total_revenue, 2) AS total_revenue,
    RANK() OVER (PARTITION BY Country ORDER BY total_revenue DESC) AS revenue_rank_in_country
FROM customer_revenue
ORDER BY Country, revenue_rank_in_country;


-- ============================================================
-- 5. WINDOW FUNCTION - DENSE_RANK() + CTE
--    Top 5 best-selling products WITHIN each country
-- ============================================================
WITH product_country_revenue AS (
    SELECT
        Country,
        StockCode,
        Description,
        SUM(Quantity * UnitPrice) AS revenue
    FROM online_retail
    WHERE Quantity > 0
    GROUP BY Country, StockCode, Description
),
ranked_products AS (
    SELECT
        *,
        DENSE_RANK() OVER (PARTITION BY Country ORDER BY revenue DESC) AS product_rank
    FROM product_country_revenue
)
SELECT
    Country,
    StockCode,
    Description,
    ROUND(revenue, 2) AS revenue,
    product_rank
FROM ranked_products
WHERE product_rank <= 5
ORDER BY Country, product_rank;


-- ============================================================
-- 6. WINDOW FUNCTION - running total (frame clause)
--    Monthly revenue trend + cumulative revenue over time
-- ============================================================
WITH monthly_revenue AS (
    SELECT
        DATE_FORMAT(InvoiceDate, '%Y-%m') AS sales_month,
        SUM(Quantity * UnitPrice) AS revenue
    FROM online_retail
    WHERE Quantity > 0
    GROUP BY DATE_FORMAT(InvoiceDate, '%Y-%m')
)
SELECT
    sales_month,
    ROUND(revenue, 2) AS monthly_revenue,
    ROUND(SUM(revenue) OVER (ORDER BY sales_month), 2) AS running_total_revenue
FROM monthly_revenue
ORDER BY sales_month;


-- ============================================================
-- 7. WINDOW FUNCTION - NTILE()
--    Segment customers into 4 spend-based tiers (quartiles)
-- ============================================================
WITH customer_totals AS (
    SELECT
        CustomerID,
        SUM(Quantity * UnitPrice) AS total_revenue
    FROM online_retail
    WHERE CustomerID IS NOT NULL AND Quantity > 0
    GROUP BY CustomerID
)
SELECT
    CustomerID,
    ROUND(total_revenue, 2) AS total_revenue,
    NTILE(4) OVER (ORDER BY total_revenue DESC) AS spend_quartile
    -- quartile 1 = top spenders, quartile 4 = lowest spenders
FROM customer_totals
ORDER BY total_revenue DESC;


-- ============================================================
-- 8. JOIN + date logic
--    Each customer's first purchase, last purchase, and
--    "days since last purchase" as of the latest date in the dataset
-- ============================================================
SELECT
    c.CustomerID,
    c.Country,
    MIN(o.InvoiceDate) AS first_purchase,
    MAX(o.InvoiceDate) AS last_purchase,
    DATEDIFF(
        (SELECT MAX(InvoiceDate) FROM online_retail),
        MAX(o.InvoiceDate)
    ) AS days_since_last_purchase
FROM online_retail o
JOIN customers c ON o.CustomerID = c.CustomerID
WHERE o.Quantity > 0
GROUP BY c.CustomerID, c.Country
ORDER BY days_since_last_purchase DESC;
