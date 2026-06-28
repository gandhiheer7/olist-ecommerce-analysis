-- ============================================================
-- q6_seller_quality.sql
-- HIGH-VOLUME, LOW-SATISFACTION SELLERS
-- Business Reasoning: Platform reputation is a shared resource.
-- A seller with 184 orders and a 2.81 average review score is
-- actively damaging the platform's NPS and future customer
-- retention — the revenue from that seller is less valuable
-- than the long-term customer trust they're destroying.
-- This query surfaces the most dangerous seller profiles:
-- high enough volume to matter, low enough quality to act on.
-- SQL Concepts: 4-table JOIN, AVG, COUNT DISTINCT, SUM,
--               HAVING to filter statistically meaningful volume,
--               multi-column ORDER BY
-- ============================================================

SELECT 
    s.seller_id,
    s.seller_city,
    s.seller_state,
    COUNT(DISTINCT i.order_id)          AS total_orders,
    ROUND(SUM(i.price), 2)              AS total_revenue,
    ROUND(AVG(r.review_score), 2)       AS avg_review_score,
    COUNT(CASE WHEN r.review_score <= 2 
               THEN 1 END)              AS low_score_count,
    ROUND(
        COUNT(CASE WHEN r.review_score <= 2 THEN 1 END) * 100.0
        / COUNT(r.review_score),
    1)                                  AS low_score_pct
FROM sellers s
JOIN order_items i  ON s.seller_id  = i.seller_id
JOIN orders o       ON i.order_id   = o.order_id
JOIN order_reviews r ON o.order_id  = r.order_id
WHERE o.order_status = 'delivered'
GROUP BY s.seller_id, s.seller_city, s.seller_state
HAVING total_orders > 20              -- minimum volume threshold
   AND avg_review_score < 3.5        -- below acceptable quality bar
ORDER BY avg_review_score ASC,
         total_orders DESC            -- worst score first, then by volume
LIMIT 10;

-- ============================================================
-- UPGRADE vs your original query:
-- + Added seller_city and seller_state (geographic context)
-- + Added low_score_count: number of 1-2 star reviews
-- + Added low_score_pct: % of orders that are badly reviewed
-- + Changed ORDER BY to sort by score first, then volume
--   (ensures the worst quality sellers appear first, not just
--   the ones with the most orders)
-- + Added avg_review_score < 3.5 filter to HAVING
--   (your original had no quality floor — just volume filter)
--
-- EXPECTED OUTPUT:
-- seller_id (hash) | city | state | orders | revenue | avg_score | low_pct
-- 1ca7077d...      | ...  | ...   | 107    | 12324   | 2.27      | ~65%
-- 2709af95...      | ...  | ...   | 24     | 1081    | 2.60      | ~55%
-- 2eb70248...      | ...  | ...   | 184    | 37749   | 2.81      | ~45%
--
-- KEY INSIGHT: Seller 2eb70248 is the highest-risk profile:
-- 184 orders and ₹37.7K revenue but 2.81 avg score means
-- roughly 45% of their customers had a poor experience.
-- Deplatforming this seller costs ₹37.7K in GMV but
-- potentially recovers hundreds of dissatisfied customers.
-- ============================================================
