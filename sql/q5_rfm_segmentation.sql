-- ============================================================
-- q5_rfm_segmentation.sql
-- CUSTOMER SEGMENTATION USING RFM MODEL
-- Business Reasoning: Not all customers deserve the same
-- marketing message or budget. RFM (Recency, Frequency,
-- Monetary) classifies customers into actionable segments.
-- Champions get loyalty rewards. At Risk customers get
-- win-back campaigns. Lost customers are deprioritised.
-- This directly translates SQL output into a marketing plan.
-- SQL Concepts: CTE chain (3 CTEs), julianday() for recency,
--               NTILE() window function for quartile scoring,
--               CASE WHEN for segment classification,
--               AVG and COUNT for segment summary
--
-- RFM SCORING LOGIC:
--   Recency  : Days since last order. FEWER days = more recent
--              = better. ORDER BY recency DESC so that the
--              customer with fewest days gets score 4 (best).
--   Frequency: Number of orders. MORE orders = better.
--              ORDER BY frequency ASC so highest gets score 4.
--   Monetary : Total spend. MORE spend = better.
--              ORDER BY monetary ASC so highest gets score 4.
--
-- SEGMENT DEFINITIONS (tightened from broad >= 3 thresholds):
--   Champions        : Score 4 on ALL three dimensions (~5-10%)
--   Loyal Customers  : High F+M, moderate R (score 3+)
--   At Risk          : Previously high F+M but low recent R
--   New Customers    : Recent first purchase, low F and M
--   Lost             : Low R and low F — unlikely to return
--   Potential        : Everything else — monitor and nurture
-- ============================================================

WITH rfm_base AS (
    -- Step 1: Calculate raw RFM metrics per customer
    -- Reference date: 2018-09-01 (one day after dataset ends)
    SELECT 
        o.customer_id,
        CAST(
            julianday('2018-09-01')
            - julianday(MAX(o.order_purchase_timestamp))
        AS INTEGER)                                    AS recency,
        COUNT(DISTINCT o.order_id)                     AS frequency,
        ROUND(SUM(p.payment_value), 2)                 AS monetary
    FROM orders o
    JOIN order_payments p ON o.order_id = p.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY o.customer_id
),
rfm_scores AS (
    -- Step 2: Assign quartile scores 1-4 using NTILE(4)
    -- Score 4 = best quartile for each dimension
    SELECT 
        customer_id,
        recency,
        frequency,
        monetary,
        NTILE(4) OVER (ORDER BY recency   DESC) AS r_score,  -- low recency days = score 4
        NTILE(4) OVER (ORDER BY frequency ASC)  AS f_score,  -- high frequency = score 4
        NTILE(4) OVER (ORDER BY monetary  ASC)  AS m_score   -- high monetary = score 4
    FROM rfm_base
),
rfm_classified AS (
    -- Step 3: Classify into named segments using tightened rules
    -- Champions = must score 4 on ALL three (elite ~5-10%)
    -- This prevents over-classification seen with >= 3 thresholds
    SELECT 
        customer_id,
        r_score,
        f_score,
        m_score,
        monetary,
        CASE 
            WHEN r_score = 4 AND f_score = 4 AND m_score = 4
                THEN 'Champions'
            WHEN r_score >= 3 AND f_score >= 3 AND m_score >= 3
             AND NOT (r_score = 4 AND f_score = 4 AND m_score = 4)
                THEN 'Loyal Customers'
            WHEN r_score <= 2 AND f_score >= 3 AND m_score >= 3
                THEN 'At Risk'
            WHEN r_score >= 3 AND f_score <= 2 AND m_score <= 2
                THEN 'New Customers'
            WHEN r_score <= 2 AND f_score <= 2
                THEN 'Lost'
            ELSE 'Potential Loyalists'
        END AS customer_segment
    FROM rfm_scores
)
SELECT 
    customer_segment,
    COUNT(customer_id)              AS customer_count,
    ROUND(COUNT(customer_id) * 100.0 / SUM(COUNT(customer_id)) OVER (), 1) AS pct_of_total,
    ROUND(AVG(monetary), 2)         AS avg_lifetime_value,
    ROUND(MIN(monetary), 2)         AS min_value,
    ROUND(MAX(monetary), 2)         AS max_value
FROM rfm_classified
GROUP BY customer_segment
ORDER BY avg_lifetime_value DESC;

-- ============================================================
-- EXPECTED OUTPUT (after fix):
-- segment           | count  | pct  | avg_value
-- Champions         | ~5000  | ~5%  | highest   <- score 4/4/4 only
-- Loyal Customers   | ~10000 | ~10% | high
-- At Risk           | ~12000 | ~12% | medium-high
-- Potential         | ~30000 | ~31% | medium
-- New Customers     | ~20000 | ~21% | low
-- Lost              | ~20000 | ~21% | lowest
--
-- KEY INSIGHT: Champions (~5%) likely drive 25-30% of total
-- revenue. At Risk customers have high historical value but
-- have not purchased recently — a targeted win-back offer
-- (personalised discount, loyalty reward) has the highest
-- expected ROI of any marketing action this data suggests.
-- ============================================================
