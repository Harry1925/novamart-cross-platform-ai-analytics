# NovaMart — Cross-Platform AI Analytics & Text-to-SQL Benchmark

A cross-platform e-commerce analytics project using the Olist dataset. It prepares a shared analytical model, implements 16 business KPIs, and evaluates natural-language analytics capabilities where platform access allows.

## Project objective

Build a consistent KPI and analytics foundation across **Databricks, BigQuery, and Microsoft Fabric**, then assess how business users can ask questions in natural language.

The analytics work was implemented across the three platforms. Databricks Genie was tested with representative questions. A full three-platform data-agent comparison could not be completed because BigQuery billing and Fabric capacity prerequisites were unavailable.

## Architecture at a glance

`Olist source data → platform tables → delivery_performance → KPI SQL → validation → Genie testing`

The model contains 10 tables:

- `customers`, `orders`, `order_items`, `order_payments`, `order_reviews`
- `products`, `sellers`, `geolocation`, `category_translation`
- `delivery_performance` (derived from order and delivery dates)

## KPI benchmark

The project defines 16 business KPIs, including overall business performance, monthly revenue and growth, category and state revenue, repeat customers, cancellations, delivery performance, payment methods, reviews, customer spending, and seller rankings.

See [Business KPI Definitions](docs/Business_KPI_Definitions.md) for calculation rules and [KPI Changes and Corrections](docs/KPI_Changes_and_Corrections.md) for documented query changes.

## Platform work

| Platform | Work documented | Agent evaluation status |
|---|---|---|
| Databricks | 10-table model, KPI SQL, validation, Genie configuration and representative tests | Genie tested with five representative question areas |
| BigQuery | Dataset, validation and KPI SQL | Agent configuration prepared; save/publish blocked because billing was unavailable |
| Microsoft Fabric | Warehouse, imported tables, delivery-performance table and KPI SQL | Data Agent unavailable on assigned capacity; F2-or-higher capacity required |

## Repository guide

- [Final project report](docs/FINAL_PROJECT_REPORT.md) — implementation summary, results, limitations.
- [Business KPI definitions](docs/Business_KPI_Definitions.md) — shared KPI meanings and calculation rules.
- [KPI validation matrix](docs/KPI_VALIDATION_MATRIX.md) — evidence-based status for all 16 KPIs across Databricks, BigQuery, and Fabric.
- [KPI changes and corrections](docs/KPI_Changes_and_Corrections.md) — query provenance and corrections.
- [Databricks SQL](sql/databricks/) — [folder guide](sql/databricks/README.md), data model, KPI queries, and validation.
- [BigQuery SQL](sql/bigquery/) — [folder guide](sql/bigquery/README.md), validation, delivery-performance, and KPI queries.
- [Fabric SQL](sql/fabric/) — [folder guide](sql/fabric/README.md), delivery-performance and KPI queries.
- [Genie evaluation results](evidence/genie/GENIE_EVALUATION_RESULTS.md) — prompts and response summaries from the supplied export.
- [Screenshots evidence](evidence/screenshots/) — five platform screenshots with a [screenshot index](evidence/screenshots/README.md).

## Important calculation rules

- Product revenue = `SUM(order_items.price)`; freight is excluded.
- Payment value = `SUM(order_payments.payment_value)`.
- Count orders using distinct `order_id`.
- Count unique customers using distinct `customer_unique_id`.
- Late delivery means actual delivery is later than estimated delivery.
- Late-delivery rate excludes orders that were not delivered.
- Pre-aggregate payment rows by order before joining to order-item rows to avoid multiplying payment values.

## Key validation notes

- The monthly revenue growth correction documented in the Databricks KPI SQL uses a continuous calendar, fills missing months with zero, and returns NULL growth when the previous month's revenue is zero. The Fabric and BigQuery SQL versions should be checked separately before claiming identical month-gap behavior.
- The later corrected delivery result recorded in the Genie export is 7,827 late orders out of 96,476 delivered orders (8.11%). The earlier result (6.77%) is retained in the evidence as the pre-correction result.
- SQL files document the project implementation, but their presence does not prove every query was independently executed or that every KPI was reconciled across all platforms.

## Project status and limitations

This repository records the SQL, KPI definitions, corrections, and available Genie evaluation evidence. Databricks Genie was tested; BigQuery agent evaluation was blocked by unavailable billing, and Fabric Data Agent evaluation was blocked by the assigned capacity. Therefore, this is a **partially completed cross-platform agent benchmark**, not a completed three-platform agent comparison.

For the concise implementation details and boundaries of completed work, start with the [final project report](docs/FINAL_PROJECT_REPORT.md).
