-- ============================================================
-- q1_category_revenue.sql
-- REVENUE vs VOLUME vs AVERAGE ORDER VALUE BY CATEGORY
-- Business Reasoning: Total revenue and order volume tell
-- different stories. A category with fewer orders but higher
-- average order value (AOV) is a premium segment — it should
-- receive targeted high-value marketing, not volume promotions.
-- Understanding this split lets the business allocate marketing
-- budget and warehouse space more efficiently.
-- SQL Concepts: JOIN (3 tables), GROUP BY, SUM, COUNT DISTINCT,
--               ROUND, calculated column (AOV), ORDER BY
-- ============================================================

SELECT 
    t.product_category_name_english                          AS category,
    COUNT(DISTINCT i.order_id)                               AS total_orders,
    ROUND(SUM(i.price), 2)                                   AS total_revenue,
    ROUND(SUM(i.price) / COUNT(DISTINCT i.order_id), 2)     AS avg_order_value
FROM order_items i
JOIN products p         ON i.product_id = p.product_id
JOIN category_translation t 
                        ON p.product_category_name = t.product_category_name
GROUP BY category
ORDER BY total_revenue DESC
LIMIT 10;

-- ============================================================
-- EXPECTED OUTPUT (top 3 rows approx):
-- category           | total_orders | total_revenue | avg_order_value
-- health_beauty      | 8836         | 1258681.34    | ~142
-- watches_gifts      | 5624         | 1205005.68    | ~214   <- HIGH AOV
-- bed_bath_table     | 9417         | 1036988.68    | ~110
--
-- KEY INSIGHT: watches_gifts has 40% fewer orders than
-- bed_bath_table but generates almost the same revenue —
-- because AOV is ~2x higher. These two categories need
-- completely different marketing strategies.
-- ============================================================
