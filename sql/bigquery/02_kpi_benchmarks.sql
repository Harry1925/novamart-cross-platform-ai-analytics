WITH order_metrics AS (
    SELECT
        COUNT(DISTINCT order_id) AS total_orders
    FROM `novamart-cross-platform.novamart_analytics.orders`
),
customer_metrics AS (
    SELECT
        COUNT(DISTINCT customer_unique_id) AS unique_customers
    FROM `novamart-cross-platform.novamart_analytics.customers`
),
payment_metrics AS (
    SELECT
        ROUND(SUM(payment_value), 2) AS total_revenue,
        COUNT(DISTINCT order_id) AS paid_orders
    FROM `novamart-cross-platform.novamart_analytics.order_payments`
)

SELECT
    o.total_orders,
    c.unique_customers,
    p.total_revenue,
    ROUND(SAFE_DIVIDE(p.total_revenue, p.paid_orders), 2)
        AS average_order_value
FROM order_metrics o
CROSS JOIN customer_metrics c
CROSS JOIN payment_metrics p;
