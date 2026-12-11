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

ORDER BY table_name;



-- 1. Orders referencing missing customers
SELECT
  'Orders with missing customers' AS validation_check,
  COUNT(*) AS invalid_records
FROM `novamart-cross-platform.novamart_analytics.orders` o
LEFT JOIN `novamart-cross-platform.novamart_analytics.customers` c
  ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL

UNION ALL

-- 2. Order items referencing missing orders
SELECT
  'Order items with missing orders',
  COUNT(*)
FROM `novamart-cross-platform.novamart_analytics.order_items` i
LEFT JOIN `novamart-cross-platform.novamart_analytics.orders` o
  ON i.order_id = o.order_id
WHERE o.order_id IS NULL

UNION ALL

-- 3. Order items referencing missing products
SELECT
  'Order items with missing products',
  COUNT(*)
FROM `novamart-cross-platform.novamart_analytics.order_items` i
LEFT JOIN `novamart-cross-platform.novamart_analytics.products` p
  ON i.product_id = p.product_id
WHERE p.product_id IS NULL

UNION ALL

-- 4. Payments referencing missing orders
SELECT
  'Payments with missing orders',
  COUNT(*)
FROM `novamart-cross-platform.novamart_analytics.order_payments` p
LEFT JOIN `novamart-cross-platform.novamart_analytics.orders` o
  ON p.order_id = o.order_id
WHERE o.order_id IS NULL

UNION ALL

-- 5. Reviews referencing missing orders
SELECT
  'Reviews with missing orders',
  COUNT(*)
FROM `novamart-cross-platform.novamart_analytics.order_reviews` r
LEFT JOIN `novamart-cross-platform.novamart_analytics.orders` o
  ON r.order_id = o.order_id
WHERE o.order_id IS NULL

UNION ALL

-- 6. Order items referencing missing sellers
SELECT
  'Order items with missing sellers',
  COUNT(*)
FROM `novamart-cross-platform.novamart_analytics.order_items` i
LEFT JOIN `novamart-cross-platform.novamart_analytics.sellers` s
  ON i.seller_id = s.seller_id
WHERE s.seller_id IS NULL

ORDER BY validation_check;
