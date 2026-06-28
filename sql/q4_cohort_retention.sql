-- ============================================================
-- q4_cohort_retention.sql
-- CUSTOMER COHORT RETENTION ANALYSIS
-- Business Reasoning: Acquiring a customer is expensive.
-- Retaining them is 5-7x cheaper. Cohort analysis groups
-- customers by their FIRST purchase month and tracks what
-- percentage ever came back. A declining retention rate
-- across newer cohorts signals a product or experience
-- problem that aggregate metrics hide entirely.
-- SQL Concepts: CTE chain (2 CTEs), MIN() to find first
--               purchase, LEFT JOIN for retention check,
--               COUNT DISTINCT, calculated retention %
--
-- METHODOLOGY NOTE: This query measures LIFETIME retention —
-- whether a customer made any purchase after their first,
-- with no time window constraint. This approach maximises
-- cohort size per month for statistical reliability.
-- Limitation: A customer who returns 18 months later still
-- counts as "retained," which may overstate operational
-- retention. For a 90-day or 180-day window version,
-- add: AND julianday(o.order_purchase_timestamp)
--          - julianday(fp.first_order_date) <= 180
-- to the repeat_purchases CTE WHERE clause.
-- ============================================================

WITH first_purchase AS (
    -- Step 1: Identify each customer's first purchase month
    -- and exact date (needed for time-window version)
    SELECT 
        customer_id,
        MIN(order_purchase_timestamp)                          AS first_order_date,
        strftime('%Y-%m', MIN(order_purchase_timestamp))       AS cohort_month
    FROM orders
    GROUP BY customer_id
),
repeat_purchases AS (
    -- Step 2: Find customers who placed any order AFTER
    -- their first purchase month (lifetime retention)
    SELECT DISTINCT o.customer_id
    FROM orders o
    JOIN first_purchase fp ON o.customer_id = fp.customer_id
    WHERE strftime('%Y-%m', o.order_purchase_timestamp) > fp.cohort_month
)
SELECT 
    fp.cohort_month,
    COUNT(DISTINCT fp.customer_id)                             AS cohort_size,
    COUNT(DISTINCT rp.customer_id)                             AS returned,
    ROUND(
        COUNT(DISTINCT rp.customer_id) * 100.0
        / COUNT(DISTINCT fp.customer_id),
    1)                                                         AS retention_pct
FROM first_purchase fp
LEFT JOIN repeat_purchases rp ON fp.customer_id = rp.customer_id
-- LEFT JOIN ensures customers who never returned
-- still appear with returned = 0, not excluded
GROUP BY fp.cohort_month
ORDER BY fp.cohort_month;

-- ============================================================
-- EXPECTED OUTPUT (selected rows):
-- cohort_month | cohort_size | returned | retention_pct
-- 2016-10      | ~300        | ~30      | ~10%
-- 2017-01      | ~800        | ~50      | ~6%
-- 2017-11      | ~6000       | ~200     | ~3%  <- Large cohort, low retention
--
-- KEY INSIGHT: Olist has structurally low repeat purchase
-- rates (typical for marketplace models vs subscription).
-- Early cohorts (2016) show higher retention than later
-- ones — likely because early adopters are more engaged.
-- Large Black Friday cohorts (Nov 2017) show very low
-- retention — deal-hunters who don't return at regular prices.
-- ============================================================
