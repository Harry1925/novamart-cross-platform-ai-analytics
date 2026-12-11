-- NovaMart Databricks validation queries
-- Source: exported notebook cells 22, 38, 39, 41 and 46; relationship checks
-- are translated from the notebook's PySpark validation dictionary in cell 11.

-- 1. Referential integrity: each query should return zero invalid records.
SELECT COUNT(*) AS invalid_orders_without_customer
FROM workspace.novamart_analytics.orders o
LEFT ANTI JOIN workspace.novamart_analytics.customers c ON o.customer_id = c.customer_id;

SELECT COUNT(*) AS invalid_order_items_without_order
FROM workspace.novamart_analytics.order_items oi
LEFT ANTI JOIN workspace.novamart_analytics.orders o ON oi.order_id = o.order_id;

SELECT COUNT(*) AS invalid_order_items_without_product
FROM workspace.novamart_analytics.order_items oi
LEFT ANTI JOIN workspace.novamart_analytics.products p ON oi.product_id = p.product_id;

SELECT COUNT(*) AS invalid_order_items_without_seller
FROM workspace.novamart_analytics.order_items oi
LEFT ANTI JOIN workspace.novamart_analytics.sellers s ON oi.seller_id = s.seller_id;

SELECT COUNT(*) AS invalid_payments_without_order
FROM workspace.novamart_analytics.order_payments p
LEFT ANTI JOIN workspace.novamart_analytics.orders o ON p.order_id = o.order_id;

SELECT COUNT(*) AS invalid_reviews_without_order
FROM workspace.novamart_analytics.order_reviews r
LEFT ANTI JOIN workspace.novamart_analytics.orders o ON r.order_id = o.order_id;

-- 2. Review data-quality checks (notebook cell 22).
SELECT
    COUNT(*) AS total_records,

    SUM(CASE WHEN order_id IS NULL
        OR NOT (order_id RLIKE '^[0-9a-fA-F]{32}$')
        THEN 1 ELSE 0 END) AS invalid_order_ids,

    SUM(CASE WHEN review_id IS NULL
        OR NOT (review_id RLIKE '^[0-9a-fA-F]{32}$')
        THEN 1 ELSE 0 END) AS invalid_review_ids,

    SUM(CASE WHEN review_score IS NULL
        OR review_score NOT BETWEEN 1 AND 5
        THEN 1 ELSE 0 END) AS invalid_review_scores

FROM workspace.novamart_analytics.order_reviews;

-- 3. Delivery status distribution (notebook cell 46).
SELECT
    delivery_status,
    COUNT(*) AS order_count
FROM workspace.novamart_analytics.delivery_performance
GROUP BY delivery_status
ORDER BY order_count DESC;

-- 4. Late-order count and delay range (notebook cell 38).
-- CHECK THE UPDATED LATE-ORDER COUNT.
SELECT
    COUNT(*) AS total_late_orders,
    MIN(delay_days) AS minimum_delay_days,
    MAX(delay_days) AS maximum_delay_days
FROM workspace.novamart_analytics.delivery_performance
WHERE delivery_status = 'Late';

-- 5. Independent late-order check from source order timestamps (cell 39).
-- Check late orders using original timestamps
-- Why this check?
-- This bypasses delivery_performance completely and calculates late orders directly from the original orders table.
SELECT
    COUNT(*) AS late_orders,
    MIN(
        DATEDIFF(
            DATE(order_delivered_customer_date),
            DATE(order_estimated_delivery_date)
        )
    ) AS minimum_delay_days,
    MAX(
        DATEDIFF(
            DATE(order_delivered_customer_date),
            DATE(order_estimated_delivery_date)
        )
    ) AS maximum_delay_days
FROM workspace.novamart_analytics.orders
WHERE order_delivered_customer_date IS NOT NULL
  AND order_estimated_delivery_date IS NOT NULL
  AND DATE(order_delivered_customer_date) >
      DATE(order_estimated_delivery_date);
