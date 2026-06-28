-- ============================================================
-- q0_data_quality.sql
-- PRE-ANALYSIS DATA QUALITY AUDIT
-- Run this BEFORE any other query.
-- Business Reasoning: Trustworthy analysis requires trustworthy
-- data. This audit documents nulls, row counts, and date ranges
-- across every table used in this project. Findings are documented
-- in the README and influence how each analysis query is filtered.
-- ============================================================

-- 1. Row counts and null checks across core tables
SELECT 'orders' AS table_name,
    COUNT(*)                                         AS total_rows,
    COUNT(order_delivered_customer_date)             AS non_null_delivery_date,
    COUNT(*) - COUNT(order_delivered_customer_date)  AS null_delivery_count,
    ROUND(
        (COUNT(*) - COUNT(order_delivered_customer_date)) * 100.0 / COUNT(*),
    1)                                               AS null_delivery_pct,
    MIN(order_purchase_timestamp)                    AS earliest_record,
    MAX(order_purchase_timestamp)                    AS latest_record
FROM orders

UNION ALL

SELECT 'order_reviews',
    COUNT(*),
    COUNT(review_score),
    COUNT(*) - COUNT(review_score),
    ROUND((COUNT(*) - COUNT(review_score)) * 100.0 / COUNT(*), 1),
    NULL,
    NULL
FROM order_reviews

UNION ALL

SELECT 'order_items',
    COUNT(*),
    COUNT(price),
    COUNT(*) - COUNT(price),
    ROUND((COUNT(*) - COUNT(price)) * 100.0 / COUNT(*), 1),
    NULL,
    NULL
FROM order_items

UNION ALL

SELECT 'customers',
    COUNT(*),
    COUNT(customer_city),
    COUNT(*) - COUNT(customer_city),
    ROUND((COUNT(*) - COUNT(customer_city)) * 100.0 / COUNT(*), 1),
    NULL,
    NULL
FROM customers

UNION ALL

SELECT 'products',
    COUNT(*),
    COUNT(product_category_name),
    COUNT(*) - COUNT(product_category_name),
    ROUND((COUNT(*) - COUNT(product_category_name)) * 100.0 / COUNT(*), 1),
    NULL,
    NULL
FROM products;


-- 2. Order status distribution
-- Expected output: understand how many orders are delivered vs cancelled
SELECT 
    order_status,
    COUNT(*)                                   AS count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1) AS pct_of_total
FROM orders
GROUP BY order_status
ORDER BY count DESC;


-- 3. Partial month detection
-- Flags months with fewer than 20 days of data — these distort MoM% calculations
SELECT 
    strftime('%Y-%m', order_purchase_timestamp) AS order_month,
    COUNT(DISTINCT strftime('%d', order_purchase_timestamp)) AS days_with_orders,
    COUNT(*) AS total_orders
FROM orders
WHERE order_purchase_timestamp IS NOT NULL
GROUP BY order_month
HAVING days_with_orders < 20
ORDER BY order_month;
-- Expected: 2016-09, 2016-12, 2018-09 should appear here
-- These are excluded from q3_monthly_revenue.sql


-- 4. Review score distribution
SELECT 
    review_score,
    COUNT(*)                                   AS count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1) AS pct
FROM order_reviews
WHERE review_score IS NOT NULL
GROUP BY review_score
ORDER BY review_score;
