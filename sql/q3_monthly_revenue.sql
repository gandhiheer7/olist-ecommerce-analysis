-- ============================================================
-- q3_monthly_revenue.sql
-- MONTHLY REVENUE TREND WITH MONTH-OVER-MONTH GROWTH %
-- Business Reasoning: Understanding when revenue spikes and
-- dips allows the business to forecast cash flow, time
-- promotions (e.g., Black Friday), and identify whether
-- growth is trending up, plateauing, or declining.
-- SQL Concepts: CTE, strftime() date extraction,
--               LAG() window function, calculated MoM%
--
-- DATA QUALITY NOTE: Months 2016-09, 2016-12, and 2018-09
-- are excluded. These months have fewer than 5 days of order
-- data (confirmed by q0_data_quality.sql), making their
-- revenue figures artificially low and their MoM% values
-- misleading (-100% artefacts). Excluding them produces an
-- accurate picture of the business growth trajectory.
-- ============================================================

WITH monthly_revenue AS (
    SELECT 
        strftime('%Y-%m', o.order_purchase_timestamp) AS order_month,
        SUM(p.payment_value)                          AS revenue
    FROM orders o
    JOIN order_payments p ON o.order_id = p.order_id
    WHERE o.order_status != 'canceled'
      AND strftime('%Y-%m', o.order_purchase_timestamp) 
          NOT IN ('2016-09', '2016-12', '2018-09')   -- exclude partial months
    GROUP BY order_month
)
SELECT 
    order_month,
    ROUND(revenue, 2)                                                        AS current_month_revenue,
    ROUND(LAG(revenue) OVER (ORDER BY order_month), 2)                       AS previous_month_revenue,
    ROUND(
        (revenue - LAG(revenue) OVER (ORDER BY order_month))
        / LAG(revenue) OVER (ORDER BY order_month) * 100,
    1)                                                                       AS mom_growth_pct
FROM monthly_revenue
WHERE order_month IS NOT NULL
ORDER BY order_month;

-- ============================================================
-- EXPECTED OUTPUT (selected rows):
-- order_month | current_revenue | prev_revenue | mom_growth_pct
-- 2017-01     | 138119.76       | 53915.50     | 156.2
-- 2017-11     | 1187224.36      | 773104.35    | +53.6  <- Black Friday
-- 2017-12     | 874962.23       | 1187224.36   | -26.3  <- Post-sale drop
-- 2018-03     | 1156243.76      | 984790.19    | +17.4
--
-- KEY INSIGHT: Revenue grew ~8x from Jan 2017 to May 2018.
-- November 2017 shows +53.6% MoM — Black Friday effect.
-- The plateau from March–July 2018 (all within 1.0–1.16M)
-- suggests the business hit a growth ceiling requiring new
-- customer acquisition or category expansion to break through.
-- ============================================================
