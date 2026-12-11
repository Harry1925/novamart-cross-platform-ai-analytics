-- LISTS ALL TABLES IN OUR FABRIC WAREHOUSE
SELECT TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;

-- Create the 10th delivery performance table
CREATE TABLE delivery_performance AS
SELECT
    order_id,
    order_purchase_timestamp AS purchase_date,
    order_delivered_customer_date AS delivered_date,
    order_estimated_delivery_date AS estimated_delivery_date,
    DATEDIFF(
        DAY,
        CAST(order_purchase_timestamp AS DATE),
        CAST(order_delivered_customer_date AS DATE)
    ) AS delivery_days,
    DATEDIFF(
        DAY,
        CAST(order_estimated_delivery_date AS DATE),
        CAST(order_delivered_customer_date AS DATE)
    ) AS delay_days,
    CASE
        WHEN order_delivered_customer_date IS NULL THEN 'Not Delivered'
        WHEN CAST(order_delivered_customer_date AS DATE) >
             CAST(order_estimated_delivery_date AS DATE) THEN 'Late'
        ELSE 'On Time'
    END AS delivery_status
FROM dbo.orders;

-- Validate the delivery table
SELECT
    COUNT(*) AS total_late_orders,
    MIN(delay_days) AS minimum_delay_days,
    MAX(delay_days) AS maximum_delay_days
FROM dbo.delivery_performance
WHERE delivery_status = 'Late';

-- GETTING START WITH THE KPIS
-- 01 Overall Business Performance
WITH order_metrics AS (
    SELECT COUNT(DISTINCT order_id) AS total_orders FROM dbo.orders
),
customer_metrics AS (
    SELECT COUNT(DISTINCT customer_unique_id) AS unique_customers FROM dbo.customers
),
payment_metrics AS (
    SELECT ROUND(SUM(payment_value), 2) AS total_revenue FROM dbo.order_payments
)
SELECT
    o.total_orders,
    c.unique_customers,
    p.total_revenue,
    ROUND(p.total_revenue / NULLIF(o.total_orders, 0), 2) AS average_order_value
FROM order_metrics o
CROSS JOIN customer_metrics c
CROSS JOIN payment_metrics p;

-- 2 Monthly Revenue Trend and Growth
WITH monthly_revenue AS (
    SELECT
        DATEFROMPARTS(YEAR(o.order_purchase_timestamp), MONTH(o.order_purchase_timestamp), 1) AS revenue_month,
        SUM(p.payment_value) AS total_revenue
    FROM dbo.orders o
    JOIN dbo.order_payments p ON o.order_id = p.order_id
    GROUP BY DATEFROMPARTS(YEAR(o.order_purchase_timestamp), MONTH(o.order_purchase_timestamp), 1)
),
revenue_growth AS (
    SELECT
        revenue_month,
        total_revenue,
        LAG(total_revenue) OVER (ORDER BY revenue_month) AS previous_month_revenue
    FROM monthly_revenue
)
SELECT
    revenue_month,
    ROUND(total_revenue, 2) AS total_revenue,
    ROUND(previous_month_revenue, 2) AS previous_month_revenue,
    ROUND((total_revenue - previous_month_revenue) * 100.0 / NULLIF(previous_month_revenue, 0), 2) AS mom_growth_percentage
FROM revenue_growth
ORDER BY revenue_month;

-- 03 TOP 10 PRODUCT CATEGORIES BY REVENUE
-- RANKS PRODUCT CATEGORIES BY TOTAL PRODUCT REVENUE.
SELECT TOP 10
    COALESCE(ct.product_category_name_english, 'Unknown') AS category_name,
    ROUND(SUM(oi.price), 2) AS category_revenue,
    COUNT(DISTINCT oi.order_id) AS total_orders
FROM dbo.order_items oi
JOIN dbo.products p ON oi.product_id = p.product_id
LEFT JOIN dbo.category_translation ct ON p.product_category_name = ct.product_category_name
GROUP BY ct.product_category_name_english
ORDER BY category_revenue DESC;

-- 04 TOP 10 STATES BY REVENUE
-- RANKS CUSTOMER STATES BY TOTAL PRODUCT REVENUE.
SELECT TOP 10
    c.customer_state,
    ROUND(SUM(oi.price), 2) AS total_revenue,
    COUNT(DISTINCT o.order_id) AS total_orders
FROM dbo.orders o
JOIN dbo.customers c ON o.customer_id = c.customer_id
JOIN dbo.order_items oi ON o.order_id = oi.order_id
GROUP BY c.customer_state
ORDER BY total_revenue DESC;

-- 05 REPEAT CUSTOMER ANALYSIS
-- IDENTIFIES REPEAT CUSTOMERS BASED ON CUSTOMER UNIQUE ID.
WITH customer_orders AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS total_orders
    FROM dbo.customers c
    JOIN dbo.orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
)
SELECT
    COUNT(*) AS total_customers,
    SUM(CASE WHEN total_orders > 1 THEN 1 ELSE 0 END) AS repeat_customers,
    ROUND(
        SUM(CASE WHEN total_orders > 1 THEN 1.0 ELSE 0 END) * 100.0 /
        NULLIF(COUNT(*), 0), 2
    ) AS repeat_customer_percentage
FROM customer_orders;

-- 06 ORDER CANCELLATION RATE
-- CALCULATES CANCELED ORDERS AS A PERCENTAGE OF TOTAL ORDERS.
SELECT
    COUNT(DISTINCT order_id) AS total_orders,
    COUNT(DISTINCT CASE WHEN order_status = 'canceled' THEN order_id END) AS canceled_orders,
    ROUND(
        COUNT(DISTINCT CASE WHEN order_status = 'canceled' THEN order_id END) * 100.0 /
        NULLIF(COUNT(DISTINCT order_id), 0), 2
    ) AS cancellation_rate_percentage
FROM dbo.orders;

-- CORRECT DELIVERY STATUS AND DELAY DAYS
UPDATE dbo.delivery_performance
SET
    delay_days = DATEDIFF(DAY, CAST(estimated_delivery_date AS DATE), CAST(delivered_date AS DATE)),
    delivery_status = CASE
        WHEN delivered_date IS NULL THEN 'Not Delivered'
        WHEN CAST(delivered_date AS DATE) > CAST(estimated_delivery_date AS DATE) THEN 'Late'
        ELSE 'On Time'
    END;

-- 07 LATE DELIVERY RATE
-- CALCULATES LATE DELIVERED ORDERS AS A PERCENTAGE OF ALL DELIVERED ORDERS.
-- VALIDATE DELIVERY STATUS DIRECTLY FROM ORDERS
SELECT
    COUNT(CASE WHEN order_delivered_customer_date IS NOT NULL THEN 1 END) AS total_delivered_orders,
    COUNT(CASE WHEN order_delivered_customer_date > order_estimated_delivery_date THEN 1 END) AS late_orders,
    COUNT(CASE WHEN order_delivered_customer_date <= order_estimated_delivery_date THEN 1 END) AS on_time_orders,
    ROUND(
        COUNT(CASE WHEN order_delivered_customer_date > order_estimated_delivery_date THEN 1 END) * 100.0 /
        NULLIF(COUNT(CASE WHEN order_delivered_customer_date IS NOT NULL THEN 1 END), 0),
        2
    ) AS late_delivery_rate
FROM dbo.orders;

-- 08 AVERAGE ORDER VALUE BY CUSTOMER STATE
-- CALCULATES AVERAGE PAYMENT VALUE PER ORDER FOR EACH STATE.
WITH order_payments AS (
    SELECT order_id, SUM(payment_value) AS order_value
    FROM dbo.order_payments
    GROUP BY order_id
)
SELECT
    c.customer_state,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(AVG(p.order_value), 2) AS average_order_value
FROM dbo.orders o
JOIN dbo.customers c ON o.customer_id = c.customer_id
JOIN order_payments p ON o.order_id = p.order_id
GROUP BY c.customer_state
ORDER BY average_order_value DESC;

-- 09 PRODUCT CATEGORY REVENUE CONTRIBUTION
-- CALCULATES EACH CATEGORY'S SHARE OF TOTAL PRODUCT REVENUE.
WITH category_revenue AS (
    SELECT
        COALESCE(ct.product_category_name_english, 'Unknown') AS category_name,
        SUM(oi.price) AS total_revenue
    FROM dbo.order_items oi
    JOIN dbo.products p ON oi.product_id = p.product_id
    LEFT JOIN dbo.category_translation ct ON p.product_category_name = ct.product_category_name
    GROUP BY ct.product_category_name_english
)
SELECT
    category_name,
    ROUND(total_revenue, 2) AS total_revenue,
    ROUND(total_revenue * 100.0 / NULLIF(SUM(total_revenue) OVER (), 0), 2) AS revenue_contribution_percentage
FROM category_revenue
ORDER BY total_revenue DESC;

-- 10 TOP 10 SELLERS BY REVENUE
-- RANKS SELLERS BASED ON TOTAL PRODUCT REVENUE.
SELECT TOP 10
    s.seller_id,
    s.seller_city,
    s.seller_state,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    ROUND(SUM(oi.price), 2) AS total_revenue
FROM dbo.order_items oi
JOIN dbo.sellers s ON oi.seller_id = s.seller_id
GROUP BY s.seller_id, s.seller_city, s.seller_state
ORDER BY total_revenue DESC;

-- 11 PAYMENT METHOD DISTRIBUTION
-- ANALYZES PAYMENT METHODS BY TRANSACTION COUNT AND VALUE.
SELECT
    payment_type,
    COUNT(*) AS total_transactions,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(payment_value), 2) AS total_payment_value,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS transaction_percentage
FROM dbo.order_payments
GROUP BY payment_type
ORDER BY total_transactions DESC;

-- 12 AVERAGE REVIEW SCORE BY PRODUCT CATEGORY
-- CALCULATES CUSTOMER REVIEW SCORES FOR EACH PRODUCT CATEGORY.
SELECT
    COALESCE(ct.product_category_name_english, 'Unknown') AS category_name,
    COUNT(DISTINCT r.review_id) AS total_reviews,
    ROUND(AVG(CAST(r.review_score AS FLOAT)), 2) AS average_review_score
FROM dbo.order_reviews r
JOIN dbo.order_items oi ON r.order_id = oi.order_id
JOIN dbo.products p ON oi.product_id = p.product_id
LEFT JOIN dbo.category_translation ct ON p.product_category_name = ct.product_category_name
GROUP BY ct.product_category_name_english
ORDER BY average_review_score DESC;

-- 13 MONTHLY ORDER VOLUME
-- COUNTS TOTAL ORDERS PLACED EACH MONTH.
SELECT
    DATEFROMPARTS(YEAR(order_purchase_timestamp), MONTH(order_purchase_timestamp), 1) AS order_month,
    COUNT(DISTINCT order_id) AS total_orders
FROM dbo.orders
GROUP BY YEAR(order_purchase_timestamp), MONTH(order_purchase_timestamp)
ORDER BY order_month;

-- 14 DELIVERY DELAY BY STATE
-- CALCULATES AVERAGE DELIVERY DELAY FOR EACH CUSTOMER STATE.
SELECT
    c.customer_state,
    COUNT(DISTINCT d.order_id) AS total_late_orders,
    ROUND(AVG(CAST(d.delay_days AS FLOAT)), 2) AS average_delay_days,
    MIN(d.delay_days) AS minimum_delay_days,
    MAX(d.delay_days) AS maximum_delay_days
FROM dbo.delivery_performance d
JOIN dbo.orders o ON d.order_id = o.order_id
JOIN dbo.customers c ON o.customer_id = c.customer_id
WHERE d.delivery_status = 'Late'
GROUP BY c.customer_state
ORDER BY average_delay_days DESC;

-- 15 TOP 10 CUSTOMERS BY TOTAL SPENDING
-- RANKS CUSTOMERS BY THEIR TOTAL PAYMENT VALUE.
SELECT TOP 10
    c.customer_unique_id,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(p.payment_value), 2) AS total_spending
FROM dbo.customers c
JOIN dbo.orders o ON c.customer_id = o.customer_id
JOIN dbo.order_payments p ON o.order_id = p.order_id
GROUP BY c.customer_unique_id
ORDER BY total_spending DESC;

-- 16 SELLER PERFORMANCE RANKING
-- RANKS SELLERS BASED ON TOTAL PRODUCT REVENUE.
WITH seller_performance AS (
    SELECT
        s.seller_id,
        s.seller_city,
        s.seller_state,
        COUNT(DISTINCT oi.order_id) AS total_orders,
        SUM(oi.price) AS total_revenue
    FROM dbo.sellers s
    JOIN dbo.order_items oi ON s.seller_id = oi.seller_id
    GROUP BY s.seller_id, s.seller_city, s.seller_state
)
SELECT
    seller_id,
    seller_city,
    seller_state,
    total_orders,
    ROUND(total_revenue, 2) AS total_revenue,
    RANK() OVER (ORDER BY total_revenue DESC) AS seller_rank
FROM seller_performance
ORDER BY seller_rank;
