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
