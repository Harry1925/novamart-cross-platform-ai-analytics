-- Over all Buisness Performance
WITH order_metrics AS (
    SELECT COUNT(DISTINCT order_id) AS total_orders
    FROM `novamart-cross-platform.novamart_analytics.orders`
),
customer_metrics AS (
    SELECT COUNT(DISTINCT customer_unique_id) AS unique_customers
    FROM `novamart-cross-platform.novamart_analytics.customers`
),
payment_metrics AS (
    SELECT ROUND(SUM(payment_value), 2) AS total_revenue
    FROM `novamart-cross-platform.novamart_analytics.order_payments`
)
SELECT
    o.total_orders,
    c.unique_customers,
    p.total_revenue,
    ROUND(SAFE_DIVIDE(p.total_revenue, o.total_orders), 2)
        AS average_order_value
FROM order_metrics o
CROSS JOIN customer_metrics c
CROSS JOIN payment_metrics p;

-- 02 Monthly Revenue Trend & Growth.

WITH order_revenue AS (
    SELECT
        order_id,
        SUM(payment_value) AS revenue
    FROM
    `novamart-cross-platform.novamart_analytics.order_payments`
    GROUP BY order_id
),

monthly_revenue AS (
    SELECT
        DATE_TRUNC(DATE(o.order_purchase_timestamp), MONTH)
            AS sales_month,
        SUM(r.revenue) AS total_revenue
    FROM
    `novamart-cross-platform.novamart_analytics.orders` o
    JOIN order_revenue r
        ON o.order_id = r.order_id
    GROUP BY sales_month
),

revenue_growth AS (
    SELECT
        sales_month,
        total_revenue,
        LAG(total_revenue) OVER (
            ORDER BY sales_month
        ) AS previous_month_revenue
    FROM monthly_revenue
)

SELECT
    sales_month,
    ROUND(total_revenue, 2) AS total_revenue,
    ROUND(previous_month_revenue, 2) AS previous_month_revenue,
    ROUND(
        SAFE_MULTIPLY(
            SAFE_DIVIDE(
                total_revenue - previous_month_revenue,
                previous_month_revenue
            ),
            100
        ),
        2
    ) AS month_over_month_growth_pct
FROM revenue_growth
ORDER BY sales_month;

--  03 Top 10 Product Categories by Revenue

SELECT
    column_name,
    data_type
FROM
`novamart-cross-platform.novamart_analytics.INFORMATION_SCHEMA.COLUMNS`
WHERE table_name = 'category_translation'
ORDER BY ordinal_position;

SELECT *
FROM `novamart-cross-platform.novamart_analytics.category_translation`
LIMIT 5;


-- KPI 3: Top 10 Product Categories by Revenue

SELECT
    COALESCE(
        t.string_field_1,
        p.product_category_name
    ) AS category_name,

    COUNT(DISTINCT oi.order_id) AS total_orders,

    COUNT(*) AS total_items,

    ROUND(SUM(oi.price), 2) AS total_revenue

FROM
`novamart-cross-platform.novamart_analytics.order_items` oi

JOIN
`novamart-cross-platform.novamart_analytics.products` p
ON oi.product_id = p.product_id

LEFT JOIN
`novamart-cross-platform.novamart_analytics.category_translation` t
ON p.product_category_name = t.string_field_0

GROUP BY category_name
ORDER BY total_revenue DESC
LIMIT 10;


-- KPI 4: Top 10 States by Revenue
SELECT
    c.customer_state AS state,
    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(DISTINCT c.customer_unique_id) AS unique_customers,
    ROUND(SUM(oi.price), 2) AS total_revenue
FROM `novamart-cross-platform.novamart_analytics.orders` o
JOIN `novamart-cross-platform.novamart_analytics.customers` c
    ON o.customer_id = c.customer_id
JOIN `novamart-cross-platform.novamart_analytics.order_items` oi
    ON o.order_id = oi.order_id
GROUP BY state
ORDER BY total_revenue DESC
LIMIT 10;

select * from `novamart_analytics.orders`;
select * from `novamart_analytics.customers`;
select * from `novamart_analytics.order_payments`;

-- 05 Customer Repeat Purchase Analysis


-- KPI 5: Customer Repeat Purchase Analysis

WITH customer_orders AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS total_orders,
        MIN(DATE(o.order_purchase_timestamp)) AS first_order_date,
        MAX(DATE(o.order_purchase_timestamp)) AS last_order_date
    FROM
    `novamart-cross-platform.novamart_analytics.customers` c

    JOIN
    `novamart-cross-platform.novamart_analytics.orders` o
    ON c.customer_id = o.customer_id

    GROUP BY c.customer_unique_id
)

SELECT
    COUNT(*) AS total_customers,

    COUNTIF(total_orders = 1) AS one_time_customers,

    COUNTIF(total_orders > 1) AS repeat_customers,

    ROUND(
        SAFE_DIVIDE(
            COUNTIF(total_orders > 1),
            COUNT(*)
        ) * 100,
        2
    ) AS repeat_customer_percentage,

    ROUND(AVG(total_orders), 2) AS average_orders_per_customer

FROM customer_orders;

--  06 Order Cancellation Rate.

SELECT
    COUNT(*) AS total_orders,

    COUNTIF(order_status = 'canceled') AS cancelled_orders,

    COUNTIF(order_status = 'delivered') AS delivered_orders,

    ROUND(
        SAFE_DIVIDE(
            COUNTIF(order_status = 'canceled'),
            COUNT(*)
        ) * 100,
        2
    ) AS cancellation_rate_percentage,

    ROUND(
        SAFE_DIVIDE(
            COUNTIF(order_status = 'delivered'),
            COUNT(*)
        ) * 100,
        2
    ) AS delivery_success_percentage

FROM
`novamart-cross-platform.novamart_analytics.orders`;



-- 7: Late Delivery Rate & Logistics Performance.

SELECT
    COUNT(*) AS total_orders,

    COUNTIF(delivery_status = 'On Time') AS on_time_orders,

    COUNTIF(delivery_status = 'Late') AS late_orders,

    COUNTIF(delivery_status = 'Not Delivered') AS undelivered_orders,

    ROUND(
        SAFE_DIVIDE(
            COUNTIF(delivery_status = 'Late'),
            COUNTIF(delivery_status IN ('On Time', 'Late'))
        ) * 100,
        2
    ) AS late_delivery_percentage,

    ROUND(
        AVG(IF(delivery_status IN ('On Time', 'Late'), delivery_days, NULL)),
        2
    ) AS average_delivery_days

FROM
`novamart-cross-platform.novamart_analytics.delivery_performance`;


-- KPI 8: Average Order Value by Customer State

WITH order_revenue AS (
    SELECT
        order_id,
        SUM(payment_value) AS total_payment
    FROM
    `novamart-cross-platform.novamart_analytics.order_payments`
    GROUP BY order_id
)

SELECT
    c.customer_state AS state,

    COUNT(DISTINCT o.order_id) AS total_orders,

    ROUND(SUM(r.total_payment), 2) AS total_revenue,

    ROUND(
        SAFE_DIVIDE(
            SUM(r.total_payment),
            COUNT(DISTINCT o.order_id)
        ),
        2
    ) AS average_order_value

FROM
`novamart-cross-platform.novamart_analytics.orders` o

JOIN
`novamart-cross-platform.novamart_analytics.customers` c
ON o.customer_id = c.customer_id

JOIN order_revenue r
ON o.order_id = r.order_id

GROUP BY state
ORDER BY average_order_value DESC;




-- 09: Product Category Revenue Contribution

WITH category_revenue AS (
    SELECT
        COALESCE(
            t.string_field_1,
            p.product_category_name
        ) AS category_name,

        SUM(oi.price) AS total_category_revenue

    FROM
    `novamart-cross-platform.novamart_analytics.order_items` oi

    JOIN
    `novamart-cross-platform.novamart_analytics.products` p
    ON oi.product_id = p.product_id

    LEFT JOIN
    `novamart-cross-platform.novamart_analytics.category_translation` t
    ON p.product_category_name = t.string_field_0

    GROUP BY category_name
)

SELECT
    cr.category_name,

    ROUND(cr.total_category_revenue, 2) AS category_revenue,

    ROUND(
        SAFE_DIVIDE(
            cr.total_category_revenue,
            SUM(cr.total_category_revenue) OVER ()
        ) * 100,
        2
    ) AS revenue_contribution_percentage

FROM category_revenue cr
ORDER BY cr.total_category_revenue DESC
LIMIT 10;


-- KPI 10: Top 10 Sellers by Revenue

SELECT
    oi.seller_id,
    s.seller_city,
    s.seller_state,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    COUNT(*) AS total_items,
    ROUND(SUM(oi.price), 2) AS total_revenue

FROM
    `novamart-cross-platform.novamart_analytics.order_items` oi

JOIN
    `novamart-cross-platform.novamart_analytics.sellers` s
ON oi.seller_id = s.seller_id

GROUP BY
    oi.seller_id,
    s.seller_city,
    s.seller_state

ORDER BY
    total_revenue DESC

LIMIT 10;

-- KPI 11: Payment Method Distribution

SELECT
    payment_type,
    COUNT(*) AS total_payment_records,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(payment_value), 2) AS total_payment_value,
    ROUND(AVG(payment_value), 2) AS average_payment_value

FROM
    `novamart-cross-platform.novamart_analytics.order_payments`

GROUP BY
    payment_type

ORDER BY
    total_payment_value DESC;

-- KPI 12: Average Review Score by Product Category

SELECT
    COALESCE(
        t.string_field_1,
        p.product_category_name
    ) AS category_name,

    COUNT(DISTINCT r.review_id) AS total_reviews,

    ROUND(AVG(r.review_score), 2) AS average_review_score

FROM
    `novamart-cross-platform.novamart_analytics.order_reviews` r

JOIN
    `novamart-cross-platform.novamart_analytics.order_items` oi
ON r.order_id = oi.order_id

JOIN
    `novamart-cross-platform.novamart_analytics.products` p
ON oi.product_id = p.product_id

LEFT JOIN
    `novamart-cross-platform.novamart_analytics.category_translation` t
ON p.product_category_name = t.string_field_0

GROUP BY
    category_name

ORDER BY
    average_review_score DESC;

-- KPI 13: Monthly Order Volume

SELECT
    DATE_TRUNC(
        DATE(order_purchase_timestamp),
        MONTH
    ) AS order_month,

    COUNT(DISTINCT order_id) AS total_orders,

    COUNT(DISTINCT customer_id) AS unique_customers

FROM
    `novamart-cross-platform.novamart_analytics.orders`

GROUP BY
    order_month

ORDER BY
    order_month;

-- KPI 14: Delivery Delay by State
SELECT
    c.customer_state,
    COUNT(DISTINCT o.order_id) AS late_orders,
    ROUND(
        AVG(
            DATE_DIFF(
                DATE(o.order_delivered_customer_date),
                DATE(o.order_estimated_delivery_date),
                DAY
            )
        ), 2
    ) AS average_delay_days,
    MAX(
        DATE_DIFF(
            DATE(o.order_delivered_customer_date),
            DATE(o.order_estimated_delivery_date),
            DAY
        )
    ) AS maximum_delay_days
FROM `novamart-cross-platform.novamart_analytics.orders` o
JOIN `novamart-cross-platform.novamart_analytics.customers` c
    ON o.customer_id = c.customer_id
WHERE
    o.order_delivered_customer_date IS NOT NULL
    AND o.order_estimated_delivery_date IS NOT NULL
    AND DATE(o.order_delivered_customer_date)
        > DATE(o.order_estimated_delivery_date)
GROUP BY c.customer_state
ORDER BY average_delay_days DESC;

-- KPI 15: Top 10 Customers by Total Spending

WITH customer_spending AS (
    SELECT
        o.customer_id,
        SUM(p.payment_value) AS total_spending,
        COUNT(DISTINCT o.order_id) AS total_orders
    FROM
        `novamart-cross-platform.novamart_analytics.orders` o
    JOIN
        `novamart-cross-platform.novamart_analytics.order_payments` p
    ON o.order_id = p.order_id
    GROUP BY
        o.customer_id
)

SELECT
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,
    ROUND(SUM(cs.total_spending), 2) AS total_spending,
    SUM(cs.total_orders) AS total_orders

FROM customer_spending cs
JOIN
    `novamart-cross-platform.novamart_analytics.customers` c
ON cs.customer_id = c.customer_id

GROUP BY
    c.customer_unique_id,
    c.customer_city,
    c.customer_state

ORDER BY
    total_spending DESC

LIMIT 10;

-- KPI 16: Seller Performance Ranking

SELECT
    oi.seller_id,
    s.seller_city,
    s.seller_state,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    ROUND(SUM(oi.price), 2) AS total_revenue
FROM `novamart-cross-platform.novamart_analytics.order_items` oi
JOIN `novamart-cross-platform.novamart_analytics.sellers` s
    ON oi.seller_id = s.seller_id
GROUP BY
    oi.seller_id,
    s.seller_city,
    s.seller_state
ORDER BY total_revenue DESC
LIMIT 10;




SELECT
    COUNT(DISTINCT order_id) AS total_late_orders,
    MIN(
        DATE_DIFF(
            DATE(order_delivered_customer_date),
            DATE(order_estimated_delivery_date),
            DAY
        )
    ) AS minimum_delay_days,
    MAX(
        DATE_DIFF(
            DATE(order_delivered_customer_date),
            DATE(order_estimated_delivery_date),
            DAY
        )
    ) AS maximum_delay_days
FROM `novamart-cross-platform.novamart_analytics.orders`
WHERE
    order_delivered_customer_date IS NOT NULL
    AND order_estimated_delivery_date IS NOT NULL
    AND DATE(order_delivered_customer_date)
        > DATE(order_estimated_delivery_date);
