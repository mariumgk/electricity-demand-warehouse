# Electricity Demand Forecast Reliability and Peak-Period Review Warehouse
DS431 — Milestone 4 | Data Warehousing and Business Intelligence

## Overview
Analyze hourly actual and forecast electricity demand for CISO, ERCO, PJM, NYIS and ISNE (2022–2025). Grain: one balancing authority per UTC hour. Stack: EIA-930, Python/Colab, Supabase PostgreSQL and Power BI Desktop.

## Recorded results
175,320 fact rows; 174,853 eligible pairs (99.73%); zero duplicate grain violations; 14/14 data-quality checks; 168/168 SQL/Python comparisons; two successful ETL runs. Overall WAPE 3.41%. All 20 authority-year scope assessments are provisional; diagnostic results are not verified operational recommendations.

## Repository layout
- `etl/`: executed Colab notebook (saved connection identifiers redacted).
- `sql/`: DDL, load statements, analytical views, eight queries and BI grants.
- `data_sample/`: permitted EIA sample and source manifest (copies of exported evidence).
- `outputs/`: original exported logs, samples, query outputs and validation.
- `dashboard/`: DAX, original validation template, completed screenshot-based comparison, incomplete PBIP reference and source instructions.
- `screenshots/`: Supabase and Power BI evidence.
- `report/`: supplied final DOCX, PDF conversion and original LLM template.
- `integrity/`: disclosure, proposed contributions and final checklist.
- `assignment/`: official handout (for private course repository only).

## Reproduce
1. Open `etl/DS431_Milestone4.ipynb` in Colab, mount Drive and run setup cells. Public source CSVs are collected by script. Use a dedicated PostgreSQL 15+ Supabase course database: the notebook refreshes project tables; do not use a production database or run concurrently.
2. Enter session pooler host and user interactively, port 5432, database postgres, SSL required, password via masked prompt. Do not commit credentials.
3. Run cells in order to extract, stage, transform, load and audit. Repeat with REDOWNLOAD=False to compare counts, checksums, keys and content.
4. Run queries after `sql/03_analytics_views.sql` exists. `02_load_tables.sql` requires temporary tables and COPY inputs created by the notebook; do not run all SQL files alphabetically as a standalone migration.
5. Add full Power BI source (currently missing) and connect using read-only credentials in Import mode. Refresh after successful ETL, compare overall and CISO 2025 to `dashboard/powerbi_validation_observed.csv`. Differences reflect display rounding.
6. Review `integrity/Reproducibility_Checklist.md` and confirm disclosures and team contributions. The report is preserved as supplied; PDF is a conversion, not a separately verified live result.

## Sources
- https://www.eia.gov/electricity/gridmonitor/
- https://www.eia.gov/electricity/930-content/about.html
- https://supabase.com/docs/guides/database/connecting-to-postgres

## Submission and privacy
Use a private GitHub repository: report includes student identifiers and the course handout is included. Grant instructor access. Before public release, remove identifiers and any material not authorized for redistribution. The uploaded PBIP alone is not runnable; add the complete project. Confirm late submission acceptance (handout deadline 7 December 2026, 11:30 PM PKT). The archived evidence dates from 6 December; the report also documents later SQL reruns, but their separate full export was not supplied here..
