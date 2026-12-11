# Microsoft Fabric SQL

This folder contains the warehouse SQL for the NovaMart analytics model in the `GP-RND Fabric Shared` workspace and `NovaMart_Warehouse`.

## File

| File | Purpose |
|---|---|
| `01_fabric_kpis_and_delivery_performance.sql` | Combined script containing warehouse table inspection, creation and correction of `delivery_performance`, and the 16 KPI queries. |

## Suggested review order

1. Confirm that the warehouse contains the expected source tables under the `dbo` schema.
2. Review the delivery-performance table creation and correction statements.
3. Validate delivery classifications and row counts before running KPI queries.
4. Compare each KPI with the shared definitions in `../../docs/Business_KPI_Definitions.md`.

## Important notes

- The script uses `CREATE TABLE delivery_performance` followed by an `UPDATE`; it is not a clean repeatable deployment script. Check whether the table already exists before rerunning the creation statement.
- The monthly-growth query applies `LAG()` to observed months. It does not include the continuous-calendar gap correction documented in the Databricks KPI SQL.
- Review KPI formulas against the shared definitions before treating cross-platform outputs as equivalent.
- Fabric Data Agent evaluation was unavailable on the assigned capacity; an F2-or-higher capacity prerequisite was not met. No completed Fabric Data Agent evaluation is claimed.
- SQL files document implementation logic; they do not independently prove successful execution or full KPI reconciliation.
