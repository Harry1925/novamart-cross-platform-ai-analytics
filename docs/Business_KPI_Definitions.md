# NovaMart Business KPI Definitions

These definitions document the intended meaning of the 16-query benchmark. They are aligned with the SQL logic in \`sql/databricks/02_business_kpis.sql\`; where a query uses a particular measure, that measure is stated explicitly.

| KPI | Name | Business definition / calculation |
|---:|---|---|
| 1 | Overall business performance | Distinct orders, distinct \`customer_unique_id\` customers, total payment value, and average order value (total payment value divided by distinct orders). |
| 2 | Monthly revenue trend and growth | Monthly revenue is \`SUM(order_payments.payment_value)\` grouped by purchase month. MoM growth = \`(current month revenue - previous calendar month revenue) / previous calendar month revenue * 100\`. Missing calendar months are represented as zero; growth is NULL when the previous month is missing or zero. |
| 3 | Top 10 product categories by revenue | Sum of \`order_items.price\` by translated product category, excluding freight; rank descending and return 10 categories. |
| 4 | Top 10 states by revenue | Sum of \`order_items.price\` grouped by customer state, excluding freight; return 10 states. |
| 5 | Repeat customer analysis | Count unique customers (\`customer_unique_id\`) with more than one distinct order. |
| 6 | Order cancellation rate | Distinct cancelled orders divided by all distinct orders, multiplied by 100. Cancellation is \`order_status = 'canceled'\`. |
| 7 | Late delivery rate | Late delivered orders divided by delivered orders with a classified status of Late or On Time, multiplied by 100. Not-delivered orders are excluded from the denominator. |
| 8 | Average order value by customer state | Sum of order payment values divided by distinct orders for each customer state. Payments are pre-aggregated by order before joining to avoid multiplying payment values. |
| 9 | Product category revenue contribution | Category product revenue (\`SUM(order_items.price)\`) divided by product revenue across all categories, multiplied by 100. Freight is excluded. |
| 10 | Top 10 sellers by revenue | Sum of \`order_items.price\` per seller, with distinct order count; return the 10 highest-revenue sellers. |
| 11 | Payment method distribution | Group payment records by \`payment_type\`; show payment-record count, distinct order count, and sum of \`payment_value\`. A payment record is not necessarily a unique order. |
| 12 | Average review score by product category | Average \`review_score\` for reviews associated with products in each category; count distinct review IDs. |
| 13 | Monthly order volume | Count distinct orders by \`order_purchase_timestamp\` calendar month. |
| 14 | Delivery delay by state | For each customer state, count distinct orders classified Late, calculate average \`delay_days\`, and report maximum \`delay_days\`. Delay days = actual delivery date minus estimated delivery date. |
| 15 | Top 10 customers by total spending | Sum of payment values per \`customer_unique_id\`, with distinct order count; return the 10 highest-spending customers. Payments are pre-aggregated by order. |
| 16 | Seller performance ranking | Rank sellers by summed product price revenue, with distinct order count; freight is excluded. |

## Shared calculation rules

- **Product revenue:** \`SUM(order_items.price)\`; freight is excluded.
- **Freight value:** \`SUM(order_items.freight_value)\` when shipping charges are analyzed separately.
- **Payment value:** \`SUM(order_payments.payment_value)\`; use this for payment-based revenue and spending metrics.
- **Order count:** count distinct \`order_id\` when measuring orders.
- **Unique customers:** count distinct \`customer_unique_id\`, not customer-row IDs.
- **AOV:** total payment value divided by distinct orders.
- **Monthly grouping:** use \`order_purchase_timestamp\` unless a KPI explicitly specifies another date.
- **Late delivery:** actual delivery date is later than estimated delivery date.
- **Late-delivery-rate denominator:** delivered orders only; exclude not-delivered records.
- **Join safety:** pre-aggregate payment rows to one row per order before joining them to order-item rows, to avoid multiplying payment totals.
- **Data limitations:** do not infer profit, inventory, returns, or other measures that are not present in the source dataset.
