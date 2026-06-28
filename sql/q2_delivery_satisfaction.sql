-- ============================================================
-- q2_delivery_satisfaction.sql
-- DELIVERY SPEED vs CUSTOMER SATISFACTION BY STATE
-- Business Reasoning: Late deliveries directly erode customer
-- trust and reduce repeat purchases. By correlating delivery
-- time with review scores at the state level, the business can
-- identify which geographic regions are operational bottlenecks
-- and prioritise logistics investment where it hurts most.
-- SQL Concepts: Multi-table JOIN (3 tables), julianday() date
--               arithmetic, AVG, HAVING to filter low-volume
--               states, ORDER BY
-- ============================================================

SELECT 
    c.customer_state                                                    AS state,
    COUNT(o.order_id)                                                   AS total_orders,
    ROUND(
        AVG(
            julianday(o.order_delivered_customer_date)
            - julianday(o.order_purchase_timestamp)
        ), 1)                                                           AS avg_delivery_days,
    ROUND(AVG(r.review_score), 2)                                       AS avg_review_score
FROM orders o
JOIN customers c     ON o.customer_id   = c.customer_id
JOIN order_reviews r ON o.order_id      = r.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY state
HAVING total_orders > 100      -- exclude states with too few orders to be statistically meaningful
ORDER BY avg_delivery_days DESC;

-- ============================================================
-- EXPECTED OUTPUT (slowest states first):
-- state | total_orders | avg_delivery_days | avg_review_score
-- AM    | 145          | 26.3              | 4.22   <- anomaly: slow but good reviews
-- AL    | 398          | 24.5              | ~3.8
-- RR    | ...          | ...               | ...
--
-- KEY INSIGHT: States in the north (AM, RR, AP) have the
-- longest delivery times (26+ days) due to infrastructure
-- gaps. Cross-referencing with review scores reveals whether
-- customers in those regions have adjusted expectations
-- (higher scores despite slow delivery) or are dissatisfied.
--
-- NOTE: julianday() returns delivery time from purchase to
-- delivery — this includes processing + shipping time combined.
-- ============================================================
