# KPI Query Changes and Corrections

## KPI 2 — Monthly revenue trend and growth

### Notebook version
The exported notebook's KPI 2 query groups only the months present in the source data and applies \`LAG()\` to those observed months. If a calendar month has no orders, the next observed month is compared with the previous observed month rather than the immediately preceding calendar month.

### Repository version
\`sql/databricks/02_business_kpis.sql\` contains a calendar-based correction. It:

1. Aggregates payment value by purchase month.
2. Finds the first and last observed months.
3. Generates every calendar month between those bounds.
4. Left joins monthly revenue and fills missing months with zero.
5. Applies \`LAG()\` to the continuous monthly series.
6. Returns NULL growth when the previous month's revenue is zero or unavailable.

**Provenance:** This corrected query was reconstructed from the project review discussion because it was not present in the uploaded notebook. It must be run and revalidated in Databricks before being described as an executed notebook result.

## KPI 14 — Delivery delay by state

The exported notebook contains two implementations:

- **Original (cell 37):** \`COUNT(*) AS total_delivered_orders\`. This counts matching rows and the alias is misleading because the filter selects only \`delivery_status = 'Late'\`.
- **Later version (cell 42):** \`COUNT(DISTINCT dp.order_id) AS total_late_orders\`. This counts unique late orders and uses an accurate output name.

The later version is retained as the final recommended KPI 14 query in \`02_business_kpis.sql\`. The original is preserved here for traceability, not as the preferred query.

### KPI 14 business definition
For each customer state:

- \`total_late_orders\`: distinct orders whose delivery status is Late.
- \`average_delay_days\`: average actual-minus-estimated delivery delay for those late orders.
- \`maximum_delay_days\`: largest actual-minus-estimated delivery delay for those late orders.

Only Late records are included. The query assumes \`delivery_performance\` has a reliable order-to-customer relationship through \`orders\`. Distinct counting protects the order count from duplicate performance rows; if duplicates exist, the average and maximum may still be affected, so table uniqueness should be validated.

## Execution and validation status

- KPI 2's original observed-month \`LAG()\` query is in the notebook. The calendar-based correction is a repository-added correction and is not represented as having been executed in that notebook.
- KPI 14's two SQL versions are both present in the notebook. The later distinct-order version is selected for the repository's final KPI implementation.
