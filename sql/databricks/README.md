# Databricks SQL

- \`01_data_model.sql\`: derived delivery-performance table DDL extracted from the notebook. Review before execution because it uses \`CREATE OR REPLACE TABLE\`.
- \`02_business_kpis.sql\`: 16 KPI queries. KPI 2 is a calendar-gap correction added during project review; KPI 14 uses the later distinct-order implementation from the notebook.
- \`03_validation.sql\`: relationship, review-quality, and delivery-status validation queries.

See \`../../docs/Business_KPI_Definitions.md\` and \`../../docs/KPI_Changes_and_Corrections.md\` for definitions and provenance notes.

**Important:** The KPI SQL was extracted or reconstructed as explicitly noted. The presence of SQL in this repository is not proof that every query has been re-executed after export.
