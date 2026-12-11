-- Databricks derived delivery-performance table.
-- Extracted from notebook cell 9. This is a CREATE OR REPLACE statement;
-- review before rerunning because it replaces the existing derived table.

CREATE OR REPLACE TABLE workspace.novamart_analytics.delivery_performance AS

SELECT
    order_id,
    customer_id,
    order_status,

    TO_DATE(order_purchase_timestamp) AS purchase_date,

    TO_DATE(order_delivered_customer_date) AS delivered_date,

    TO_DATE(order_estimated_delivery_date) AS estimated_delivery_date,

    DATEDIFF(
        TO_DATE(order_delivered_customer_date),
        TO_DATE(order_purchase_timestamp)
    ) AS delivery_days,

    DATEDIFF(
        TO_DATE(order_delivered_customer_date),
        TO_DATE(order_estimated_delivery_date)
    ) AS delay_days,

    CASE
        WHEN order_delivered_customer_date IS NULL
            THEN 'Not Delivered'
        WHEN order_delivered_customer_date > order_estimated_delivery_date
            THEN 'Late'
        ELSE 'On Time'
    END AS delivery_status

FROM workspace.novamart_analytics.orders;
