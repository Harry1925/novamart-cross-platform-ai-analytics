-- Creating 10th table 
CREATE OR REPLACE TABLE
`novamart-cross-platform.novamart_analytics.delivery_performance`
AS

SELECT
    order_id,
    customer_id,
    order_status,

    DATE(order_purchase_timestamp) AS purchase_date,
    DATE(order_delivered_customer_date) AS delivered_date,
    DATE(order_estimated_delivery_date) AS estimated_delivery_date,

    TIMESTAMP_DIFF(
        order_delivered_customer_date,
        order_purchase_timestamp,
        DAY
    ) AS delivery_days,

    TIMESTAMP_DIFF(
        order_delivered_customer_date,
        order_estimated_delivery_date,
        DAY
    ) AS delay_days,

    CASE
        WHEN order_delivered_customer_date IS NULL
            THEN 'Not Delivered'
        WHEN order_delivered_customer_date >
             order_estimated_delivery_date
            THEN 'Late'
        ELSE 'On Time'
    END AS delivery_status

FROM
`novamart-cross-platform.novamart_analytics.orders`;

SELECT *
FROM `novamart-cross-platform.novamart_analytics.delivery_performance`
LIMIT 10;



SELECT
    delivery_status,
    COUNT(*) AS total_orders,
    ROUND(AVG(delivery_days), 2) AS avg_delivery_days,
    ROUND(AVG(delay_days), 2) AS avg_delay_days
FROM
`novamart-cross-platform.novamart_analytics.delivery_performance`
GROUP BY delivery_status
ORDER BY total_orders DESC;




----------------------------------------------------------------------------



SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT review_id) AS distinct_reviews,
    COUNTIF(review_id IS NULL) AS null_review_ids
FROM `novamart-cross-platform.novamart_analytics.order_reviews`;

SELECT
    COUNT(*) AS duplicate_review_groups,
    SUM(row_count - 1) AS extra_rows
FROM (
    SELECT review_id, COUNT(*) AS row_count
    FROM `novamart-cross-platform.novamart_analytics.order_reviews`
    GROUP BY review_id
    HAVING COUNT(*) > 1
);

SELECT
    review_id,
    COUNT(*) AS occurrences,
    COUNT(DISTINCT order_id) AS different_orders
FROM `novamart-cross-platform.novamart_analytics.order_reviews`
GROUP BY review_id
HAVING COUNT(*) > 1
ORDER BY occurrences DESC
LIMIT 20;

SELECT *
FROM `novamart-cross-platform.novamart_analytics.order_reviews`
WHERE review_id = '4d0e6dd087008d1f992d25ef6e1f619f'
ORDER BY order_id;

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_id) AS distinct_orders,
    COUNT(*) - COUNT(DISTINCT order_id) AS extra_order_rows
FROM `novamart-cross-platform.novamart_analytics.order_reviews`;

SELECT
    order_id,
    COUNT(*) AS review_count
FROM `novamart-cross-platform.novamart_analytics.order_reviews`
GROUP BY order_id
HAVING COUNT(*) > 1
ORDER BY review_count DESC
LIMIT 20;


-- THIS QUERY COUNTS THE RECORDS IN ALL 10 BIGQUERY TABLES SO WE CAN COMPARE THEM WITH DATABRICKS.

SELECT 'customers' AS table_name, COUNT(*) AS total_rows
FROM `novamart-cross-platform.novamart_analytics.customers`

UNION ALL
SELECT 'orders', COUNT(*)
FROM `novamart-cross-platform.novamart_analytics.orders`

UNION ALL
SELECT 'order_items', COUNT(*)
FROM `novamart-cross-platform.novamart_analytics.order_items`

UNION ALL
SELECT 'order_payments', COUNT(*)
FROM `novamart-cross-platform.novamart_analytics.order_payments`

UNION ALL
SELECT 'order_reviews', COUNT(*)
FROM `novamart-cross-platform.novamart_analytics.order_reviews`

UNION ALL
SELECT 'products', COUNT(*)
FROM `novamart-cross-platform.novamart_analytics.products`

UNION ALL
SELECT 'sellers', COUNT(*)
FROM `novamart-cross-platform.novamart_analytics.sellers`

UNION ALL
SELECT 'geolocation', COUNT(*)
FROM `novamart-cross-platform.novamart_analytics.geolocation`

UNION ALL
SELECT 'category_translation', COUNT(*)
FROM `novamart-cross-platform.novamart_analytics.category_translation`

UNION ALL
SELECT 'delivery_performance', COUNT(*)
FROM `novamart-cross-platform.novamart_analytics.delivery_performance`

ORDER BY table_name;
