# NovaMart KPI Validation Matrix

## Purpose and interpretation

This matrix separates **SQL implementation review**, **recorded platform execution evidence**, and **cross-platform reconciliation**. These are different levels of validation.

**Important:** This is an evidence-based status matrix, not a claim that all 16 KPIs have been independently rerun on all three platforms. The repository contains KPI SQL for Databricks, BigQuery, and Fabric. The available evidence does not contain a complete set of per-KPI result exports from all three platforms, so cross-platform matches are marked **Not verified** unless a specific result is documented below.

## Status legend

- **SQL present** — a corresponding query is present in the platform SQL file.
- **Logic reviewed** — the query was inspected against the shared KPI definition; this does not prove successful execution.
- **Genie result recorded** — a summarized Databricks Genie response is documented in `evidence/genie/GENIE_EVALUATION_RESULTS.md`; exact generated SQL is not included.
- **Not verified** — no sufficient evidence is currently stored to confirm execution or matching outputs.
- **Known difference** — the platform implementations intentionally or currently differ and should not be compared as identical without further work.

## KPI-by-KPI matrix

| KPI | Business measure | Databricks SQL | BigQuery SQL | Fabric SQL | Recorded Genie evidence | Cross-platform result match |
|---:|---|---|---|---|---|---|
| 1 | Overall business performance | SQL present; logic reviewed | SQL present; logic reviewed | SQL present; logic reviewed | Not recorded | Not verified |
| 2 | Monthly revenue and MoM growth | SQL present; calendar-gap correction added, requires execution recheck | SQL present; observed-month `LAG()` | SQL present; observed-month `LAG()` | Genie monthly revenue test and calendar follow-up recorded; repository correction is not proven to have been executed as a notebook cell | **Known difference** — calendar-gap handling differs |
| 3 | Top 10 product categories by revenue | SQL present; logic reviewed | SQL present; translation fields are source-schema-specific | SQL present; logic reviewed | Genie result recorded; Health & Beauty, Watches & Gifts, and Bed Bath Table were top three in the export | Not independently reconciled |
| 4 | Top 10 states by product revenue | SQL present; logic reviewed | SQL present; logic reviewed | SQL present; logic reviewed | Not recorded | Not verified |
| 5 | Repeat customer analysis | SQL present; logic reviewed | SQL present; logic reviewed | SQL present; logic reviewed | Not recorded | Not verified |
| 6 | Order cancellation rate | SQL present; logic reviewed | SQL present; logic reviewed | SQL present; logic reviewed | Not recorded | Not verified |
| 7 | Late delivery rate | SQL present; corrected delivery classification documented | SQL present; delivered-only denominator | SQL present; delivered-only denominator and source-date validation query | Genie result recorded after correction: 7,827 late / 96,476 delivered = **8.11%** | Not independently reconciled across platforms |
| 8 | AOV by customer state | SQL present; payment pre-aggregation used | SQL present; payment pre-aggregation used | SQL present; payment pre-aggregation used | Not recorded | Not verified |
| 9 | Product category revenue contribution | SQL present; logic reviewed | SQL present; logic reviewed | SQL present; logic reviewed | Not recorded | Not verified |
| 10 | Top 10 sellers by revenue | SQL present; logic reviewed | SQL present; logic reviewed | SQL present; logic reviewed | Not recorded | Not verified |
| 11 | Payment method distribution | SQL present; logic reviewed | SQL present; logic reviewed | SQL present; logic reviewed | Genie result recorded; credit card represented 78.34% of payment value in the export | Not independently reconciled |
| 12 | Average review score by product category | SQL present; logic reviewed | SQL present; logic reviewed | SQL present; logic reviewed | Not recorded | Not verified; review-to-item join behavior should be checked for multi-category orders |
| 13 | Monthly order volume | SQL present; logic reviewed | SQL present; logic reviewed | SQL present; logic reviewed | Genie result recorded: 99,441 total orders; month-span wording in the export needs checking | Not independently reconciled |
| 14 | Delivery delay by state | SQL present; distinct late-order count selected as final version | SQL present; inspect final KPI query and delivery table | SQL present; distinct late-order count | Not recorded | Not verified; state-level delay discrepancy previously observed remains unresolved |
| 15 | Top 10 customers by total spending | SQL present; payment pre-aggregation used | SQL present; review payment join grain | SQL present; review payment join grain | Not recorded | Not verified |
| 16 | Seller performance ranking | SQL present; logic reviewed | SQL present; logic reviewed | SQL present; logic reviewed | Not recorded | Not verified |

## Recorded numeric evidence (Databricks Genie export)

These values are copied from the documented Genie response summaries. They are **recorded platform outputs**, not independently recomputed values or cross-platform matches.

| Test | Recorded result | Qualification |
|---|---|---|
| Monthly order volume | 99,441 total orders | Export wording says 25 months from Sep 2016 to Oct 2018; those endpoints span 26 calendar months inclusive. Verify the full monthly output before claiming the month count. |
| Top product categories | Health & Beauty ~R$1.26M; Watches & Gifts ~R$1.21M; Bed Bath Table ~R$1.04M | Top-10 category total in export: ~R$8.48M. |
| Payment method distribution | Credit card 78.34%; boleto 17.92%; voucher 2.37%; debit card 1.36%; not_defined 0.00% | Percentages refer to payment value, not transaction count. |
| Monthly revenue | November 2017 peak ~R$1.19M | Export summary; exact row-level output is not included here. |
| Late delivery after correction | 96,476 delivered; 7,827 late; 88,649 on time; 8.11% late | Excludes 2,965 not-delivered orders from the rate denominator. Initial result (6.77%) is superseded by this corrected result. |

## Shared rules to apply during revalidation

1. **Product revenue:** use `SUM(order_items.price)`; exclude freight.
2. **Payment-based revenue and spending:** use `SUM(order_payments.payment_value)`.
3. **Orders:** count distinct `order_id` where the metric is an order count.
4. **Unique customers:** count distinct `customer_unique_id`.
5. **AOV:** divide payment value by distinct orders; aggregate payment rows to order grain before joining to item-level tables.
6. **Late delivery:** actual delivery date later than estimated delivery date.
7. **Late-delivery rate:** late delivered orders divided by delivered orders classified Late or On Time; exclude undelivered orders.
8. **Monthly growth:** decide whether comparison is to the immediately preceding calendar month or previous observed month. For strict calendar MoM, generate missing months and fill revenue with zero consistently on every platform.

## Remaining validation work

To upgrade this matrix from a source-review record to a fully verified cross-platform matrix:

1. Execute the 16 KPI queries in each platform against the same data snapshot.
2. Save the result exports (or screenshots plus query text) for each platform.
3. Compare row counts, key totals, category/state rankings, percentages, and null handling using the shared definitions above.
4. Investigate and resolve the previously observed state-level delivery-delay discrepancy.
5. Re-run KPI 2 with a consistent calendar-month implementation on all platforms, or explicitly retain and explain the different definitions.
6. Check KPI 12's review-to-order-item join so reviews are not unintentionally over-weighted when an order contains items from multiple categories.
7. Record the dataset refresh/snapshot date and validation date.

## Platform-agent scope

This matrix concerns the SQL KPI layer. It does not change the agent-evaluation status: Databricks Genie has representative recorded tests; BigQuery agent evaluation was blocked by billing; Fabric Data Agent evaluation was blocked by the assigned capacity prerequisite. No completed three-platform Text-to-SQL agent comparison is claimed.
