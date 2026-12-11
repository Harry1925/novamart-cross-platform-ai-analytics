# BigQuery SQL

This folder contains the BigQuery validation, derived-table, and KPI benchmark SQL for the `novamart-cross-platform.novamart_analytics` dataset.

## Files

| File | Purpose |
|---|---|
| `01_data_validation.sql` | Row-count checks for the nine source tables and relationship checks for key foreign-key references. |
| `02_data_validation.sql` | Creates `delivery_performance`, inspects delivery classifications, and includes review-quality and ten-table row-count checks. |
| `02_kpi_benchmarks.sql` | KPI query collection covering the business benchmark and additional exploratory SQL. |

## Suggested review order

1. Confirm the project and dataset names in the SQL match your BigQuery environment.
2. Run the row-count and relationship checks in `01_data_validation.sql`.
3. Review `02_data_validation.sql` before running it: it uses `CREATE OR REPLACE TABLE` for `delivery_performance`.
4. Review the KPI definitions in `../../docs/Business_KPI_Definitions.md` before comparing results.

## Important notes

- The KPI benchmark file contains exploratory statements in addition to the numbered KPI queries; review the full file and run only the intended statements.
- The BigQuery monthly-growth SQL uses the months present in the data with `LAG()`; it should not be assumed to implement the continuous-calendar correction documented for Databricks.
- BigQuery agent configuration was prepared, but saving/publishing was blocked by the project's billing prerequisite. No completed BigQuery agent evaluation is claimed.
- SQL files are implementation artifacts; their presence alone does not prove that every statement was executed successfully or reconciled against other platforms.
