-- NovaMart Databricks KPI benchmark
-- Source: exported notebook NovaMart_Cross_Notebook.ipynb.
-- KPI 2 is the calendar-gap-corrected implementation prepared during project review;
-- it was not present in the exported notebook as an executed cell.
-- KPI 14 final query uses COUNT(DISTINCT dp.order_id); original row-count version
-- is retained in docs/KPI_Changes_and_Corrections.md for traceability.

------------------------------------------------------------------------------
-- KPI 1 (extracted from notebook cell 23)
-- 1: Overall Business Performance
-- THIS QUERY CALCULATES TOTAL ORDERS, TOTAL REVENUE, UNIQUE CUSTOMERS, AND AVERAGE ORDER VALUE.
WITH order_metrics AS (
    SELECT COUNT(DISTINCT order_id) AS total_orders
    FROM workspace.novamart_analytics.orders
),
customer_metrics AS (
    SELECT COUNT(DISTINCT customer_unique_id) AS unique_customers
    FROM workspace.novamart_analytics.customers
),
payment_metrics AS (
    SELECT ROUND(SUM(payment_value), 2) AS total_revenue
    FROM workspace.novamart_analytics.order_payments
)
SELECT
    o.total_orders,
    c.unique_customers,
    p.total_revenue,
    ROUND(p.total_revenue / o.total_orders, 2) AS average_order_value
FROM order_metrics o
CROSS JOIN customer_metrics c
CROSS JOIN payment_metrics p;

------------------------------------------------------------------------------
-- KPI 2: Monthly Revenue Trend and Month-over-Month Growth
-- Corrected: generate every calendar month between the first and last observed month.
-- Missing months are assigned zero revenue before applying LAG().
-- Revenue definition: SUM(order_payments.payment_value), consistent with the original notebook KPI 2.
-- If the previous calendar month has zero revenue, growth is NULL (undefined).
WITH monthly_revenue AS (
    SELECT
        CAST(DATE_TRUNC('MONTH', o.order_purchase_timestamp) AS DATE) AS month_start,
        ROUND(SUM(p.payment_value), 2) AS monthly_revenue
    FROM workspace.novamart_analytics.orders o
    JOIN workspace.novamart_analytics.order_payments p
        ON o.order_id = p.order_id
    WHERE o.order_purchase_timestamp IS NOT NULL
    GROUP BY CAST(DATE_TRUNC('MONTH', o.order_purchase_timestamp) AS DATE)
),
month_bounds AS (
    SELECT MIN(month_start) AS first_month, MAX(month_start) AS last_month
    FROM monthly_revenue
),
month_calendar AS (
    SELECT EXPLODE(SEQUENCE(first_month, last_month, INTERVAL 1 MONTH)) AS month_start
    FROM month_bounds
),
complete_monthly_revenue AS (
    SELECT
        c.month_start,
        COALESCE(m.monthly_revenue, 0) AS monthly_revenue
    FROM month_calendar c
    LEFT JOIN monthly_revenue m
        ON c.month_start = m.month_start
),
revenue_with_previous_month AS (
    SELECT
        month_start,
        monthly_revenue,
        LAG(monthly_revenue) OVER (ORDER BY month_start) AS previous_month_revenue
    FROM complete_monthly_revenue
)
SELECT
    DATE_FORMAT(month_start, 'yyyy-MM') AS sales_month,
    monthly_revenue,
    previous_month_revenue,
    CASE
        WHEN previous_month_revenue IS NULL OR previous_month_revenue = 0 THEN NULL
        ELSE ROUND(
            (monthly_revenue - previous_month_revenue) * 100.0
            / previous_month_revenue,
            2
        )
    END AS month_over_month_growth_pct
FROM revenue_with_previous_month
ORDER BY month_start;

------------------------------------------------------------------------------
-- KPI 3 (extracted from notebook cell 26)
-- 3: Top 10 Product Categories by Revenue
-- THIS QUERY JOINS ORDER ITEMS WITH PRODUCTS AND CATEGORY TRANSLATION TO FIND THE TOP 10 PRODUCT CATEGORIES BY SALES REVENUE.
SELECT
    COALESCE(ct.product_category_name_english,p.product_category_name,'Unknown') AS category_name,
    ROUND(SUM(oi.price), 2) AS category_revenue,
    COUNT(DISTINCT oi.order_id) AS total_orders
FROM workspace.novamart_analytics.order_items oi
JOIN workspace.novamart_analytics.products p
    ON oi.product_id = p.product_id
LEFT JOIN workspace.novamart_analytics.category_translation ct
    ON p.product_category_name = ct.product_category_name
GROUP BY COALESCE(ct.product_category_name_english,p.product_category_name,'Unknown')
ORDER BY category_revenue DESC
LIMIT 10;

------------------------------------------------------------------------------
-- KPI 4 (extracted from notebook cell 27)
-- Top 10 States by Revenue
-- THIS QUERY JOINS ORDERS WITH ORDER ITEMS, GROUPS REVENUE BY CUSTOMER STATE, AND RETURNS THE TOP 10 STATES.
SELECT c.customer_state,ROUND(SUM(oi.price), 2) AS total_revenue
FROM workspace.novamart_analytics.orders o
JOIN workspace.novamart_analytics.customers c
    ON o.customer_id = c.customer_id
JOIN workspace.novamart_analytics.order_items oi
    ON o.order_id = oi.order_id
GROUP BY c.customer_state
ORDER BY total_revenue DESC
LIMIT 10;

------------------------------------------------------------------------------
-- KPI 5 (extracted from notebook cell 28)
-- KPI 5 – Repeat Customer Analysis.
SELECT COUNT(*) AS total_repeat_customers
FROM (
    SELECT c.customer_unique_id
    FROM workspace.novamart_analytics.orders o
    JOIN workspace.novamart_analytics.customers c
        ON o.customer_id = c.customer_id
    GROUP BY c.customer_unique_id
    HAVING COUNT(DISTINCT o.order_id) > 1
) repeat_customers;

------------------------------------------------------------------------------
-- KPI 6 (extracted from notebook cell 29)
-- KPI 6 – Order Cancellation Rate
SELECT
    COUNT(DISTINCT order_id) AS total_orders,
    COUNT(DISTINCT CASE
        WHEN order_status = 'canceled' THEN order_id
    END) AS cancelled_orders,
    ROUND(COUNT(DISTINCT CASE WHEN order_status = 'canceled' THEN order_id
    END) * 100.0 / COUNT(DISTINCT order_id),2) AS cancellation_rate_percentage
FROM workspace.novamart_analytics.orders;

------------------------------------------------------------------------------
-- KPI 7 (extracted from notebook cell 30)
-- 07 – Late Delivery Rate.
SELECT COUNT(*) AS total_delivered_orders,COUNT(CASE
    WHEN delivery_status = 'Late' THEN 1 END) AS late_orders,ROUND(
    COUNT(CASE WHEN delivery_status = 'Late' THEN 1 END) * 100.0 / COUNT(*),2)
    AS late_delivery_rate_percentage
FROM workspace.novamart_analytics.delivery_performance
WHERE delivery_status IN ('Late', 'On Time');

------------------------------------------------------------------------------
-- KPI 8 (extracted from notebook cell 31)
-- 8 – Average Order Value (AOV) by Customer State
SELECT c.customer_state, COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(p.payment_value) / COUNT(DISTINCT o.order_id),2)
    AS average_order_value
FROM workspace.novamart_analytics.orders o
JOIN workspace.novamart_analytics.customers c
    ON o.customer_id = c.customer_id
JOIN (
    SELECT order_id,SUM(payment_value) AS payment_value
    FROM workspace.novamart_analytics.order_payments
    GROUP BY order_id
) p
    ON o.order_id = p.order_id
GROUP BY c.customer_state
ORDER BY average_order_value DESC;

------------------------------------------------------------------------------
-- KPI 9 (extracted from notebook cell 32)
-- 09 Product Category Revenue Contribution
WITH category_revenue AS (
    SELECT
        COALESCE(ct.product_category_name_english,p.product_category_name) AS category_name,
        SUM(oi.price) AS revenue
    FROM workspace.novamart_analytics.order_items oi
    JOIN workspace.novamart_analytics.products p
        ON oi.product_id = p.product_id
    LEFT JOIN workspace.novamart_analytics.category_translation ct
        ON p.product_category_name = ct.product_category_name
    GROUP BY COALESCE(ct.product_category_name_english,p.product_category_name)
)
SELECT
    category_name,
    ROUND(revenue, 2) AS category_revenue,
    ROUND(revenue * 100.0 / SUM(revenue) OVER (),2) AS revenue_contribution_percentage
FROM category_revenue
ORDER BY category_revenue DESC
LIMIT 10;

------------------------------------------------------------------------------
-- KPI 10 (extracted from notebook cell 33)
-- 10 Top 10 Sellers by Revenue
SELECT
    oi.seller_id,
    s.seller_state,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    ROUND(SUM(oi.price), 2) AS total_revenue
FROM workspace.novamart_analytics.order_items oi
JOIN workspace.novamart_analytics.sellers s
    ON oi.seller_id = s.seller_id
GROUP BY oi.seller_id, s.seller_state
ORDER BY total_revenue DESC
LIMIT 10;

------------------------------------------------------------------------------
-- KPI 11 (extracted from notebook cell 34)
-- 11 - Payment Method Distribution
SELECT
    payment_type,
    COUNT(*) AS total_payment_records,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(payment_value), 2) AS total_payment_value
FROM workspace.novamart_analytics.order_payments
GROUP BY payment_type
ORDER BY total_payment_value DESC;

------------------------------------------------------------------------------
-- KPI 12 (extracted from notebook cell 35)
-- 12 Average Review Score by Product Category
SELECT
    COALESCE(ct.product_category_name_english,p.product_category_name) AS category_name,
    COUNT(DISTINCT r.review_id) AS total_reviews,
    ROUND(AVG(r.review_score), 2) AS average_review_score
FROM workspace.novamart_analytics.order_reviews r
JOIN workspace.novamart_analytics.order_items oi
    ON r.order_id = oi.order_id
JOIN workspace.novamart_analytics.products p
    ON oi.product_id = p.product_id
LEFT JOIN workspace.novamart_analytics.category_translation ct
    ON p.product_category_name = ct.product_category_name
GROUP BY COALESCE(ct.product_category_name_english,p.product_category_name)
ORDER BY average_review_score DESC;

------------------------------------------------------------------------------
-- KPI 13 (extracted from notebook cell 36)
-- 13 – Monthly Order Volume
SELECT
    DATE_FORMAT(order_purchase_timestamp, 'yyyy-MM') AS order_month,
    COUNT(DISTINCT order_id) AS total_orders
FROM workspace.novamart_analytics.orders
WHERE order_purchase_timestamp IS NOT NULL
GROUP BY DATE_FORMAT(order_purchase_timestamp, 'yyyy-MM')
ORDER BY order_month;

------------------------------------------------------------------------------
-- KPI 14: Delivery Delay by State
-- FINAL RECOMMENDED VERSION: counts distinct late orders, not raw rows.
-- Delay is measured as delivered_date minus estimated_delivery_date (delay_days).
-- Only records classified as Late are included in the average and maximum delay.
SELECT
    c.customer_state,
    COUNT(DISTINCT dp.order_id) AS total_late_orders,
    ROUND(AVG(dp.delay_days), 2) AS average_delay_days,
    MAX(dp.delay_days) AS maximum_delay_days
FROM workspace.novamart_analytics.delivery_performance dp
JOIN workspace.novamart_analytics.orders o
    ON dp.order_id = o.order_id
JOIN workspace.novamart_analytics.customers c
    ON o.customer_id = c.customer_id
WHERE dp.delivery_status = 'Late'
GROUP BY c.customer_state
ORDER BY average_delay_days DESC;

------------------------------------------------------------------------------
-- KPI 15 (extracted from notebook cell 43)
-- 15 – Top 10 Customers by Total Spending
SELECT
    c.customer_unique_id,
    ROUND(SUM(p.payment_value), 2) AS total_spending,
    COUNT(DISTINCT o.order_id) AS total_orders
FROM workspace.novamart_analytics.orders o
JOIN workspace.novamart_analytics.customers c
    ON o.customer_id = c.customer_id
JOIN (
    SELECT order_id,SUM(payment_value) AS payment_value
    FROM workspace.novamart_analytics.order_payments
    GROUP BY order_id
) p
    ON o.order_id = p.order_id
GROUP BY c.customer_unique_id
ORDER BY total_spending DESC
LIMIT 10;

------------------------------------------------------------------------------
-- KPI 16 (extracted from notebook cell 44)
-- 16 – Seller Performance Ranking
SELECT
    oi.seller_id,
    s.seller_state,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    ROUND(SUM(oi.price), 2) AS total_revenue,
    RANK() OVER (
        ORDER BY SUM(oi.price) DESC
    ) AS seller_rank
FROM workspace.novamart_analytics.order_items oi
JOIN workspace.novamart_analytics.sellers s
    ON oi.seller_id = s.seller_id
GROUP BY oi.seller_id, s.seller_state
ORDER BY seller_rank;
