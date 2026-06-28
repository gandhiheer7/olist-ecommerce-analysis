-- q7_kpi_summary.sql
-- Produces the 4 headline KPIs for dashboard summary row
-- Export result as kpi_summary.csv and connect in Tableau

SELECT
    ROUND(SUM(oi.price), 0)                          AS total_revenue,
    COUNT(DISTINCT o.order_id)                        AS total_orders_delivered,
    ROUND(AVG(r.review_score), 2)                     AS avg_review_score,
    ROUND(
        AVG(
            julianday(o.order_delivered_customer_date)
            - julianday(o.order_purchase_timestamp)
        ), 1)                                          AS avg_delivery_days,
    COUNT(DISTINCT o.customer_id)                      AS unique_customers,
    COUNT(DISTINCT oi.seller_id)                       AS active_sellers
FROM orders o
JOIN order_items oi   ON o.order_id   = oi.order_id
JOIN order_reviews r  ON o.order_id   = r.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL;

-- Expected output (single row):
-- total_revenue | total_orders | avg_review | avg_delivery | customers | sellers
-- 8,700,000ish  | 96,000ish    | 4.09       | 12.9 days    | 95,000ish | 3,000ish