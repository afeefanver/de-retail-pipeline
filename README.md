# Retail Sales Pipeline: Write-up

## 1. Overview
A PostgreSQL pipeline that takes one messy retail CSV (612 rows) through three layers:
Bronze (raw copy), Silver (cleaned, typed, deduplicated) and Gold (star schema plus
aggregates for analysts). All scripts are re-runnable and the full warehouse rebuilds
from `sql/run_all.sql`.

## 2. ERD
![ERD](docs/erd.png)

Grain: one row in `fct_orders` = one order line item (one product on one order).
`order_id` is unique after cleaning (600 rows, 600 distinct ids).

## 3. Why Bronze / Silver / Gold
- Bronze: all TEXT, an exact copy of the CSV, so a bad load can't alter values and I can always replay.
- Silver: one trustworthy row per fact, with real types and quality flags.
- Gold: a star schema with surrogate keys, shaped for simple, fast analyst queries.

## 4. Data quality
| Issue | Found | Decision | Reason |
|---|---|---|---|
| Exact duplicates | 12 | Drop, keep one | Would double revenue |
| Mixed date formats | 4 formats | Parse to DATE (slash = MM/DD, dash = DD-MM); 113 ambiguous rows flagged | Gold needs a real date |
| Blank values | 22 across 5 columns | Fill, impute or keep NULL by column | Keep rows without inventing data |
| Negative quantity | 5 | Keep, flag as returns | Consistent totals, so likely genuine returns |
| Total ≠ qty × price | 8 | Recompute, keep original, flag | Can't tell which field is wrong; trust qty and price |
| Casing | 6 region, 10 category rows | INITCAP | Prevents split groups |
| Blank names | 4 | Fill from same customer_id | ID is the real identity |
Row accounting: 612 Bronze − 12 duplicates = 600 Silver = 600 fact rows.

## 5. SCD Type 2
Customer 7 moved from Jasonfort/North (orders 2025-02-16 to 2025-05-18) to Port
Ronaldburgh/West (from 2025-07-09). `dim_customer` keeps both versions with
effective dates and an `is_current` flag. `fct_orders` joins each order to the version
valid on its order date, so old orders stay with North and new ones with West
(7 and 10 orders). Joining on customer_id alone would duplicate rows or rewrite history.

## 6. Performance note
<4-6 lines from your EXPLAIN ANALYZE: Seq Scan vs Index Scan, where the time went,
actual vs estimated rows. At 600 rows a Seq Scan is the right plan.>

## 7. What I'd do differently
- Incremental loads instead of a full rebuild
- Automated data quality tests, and a quarantine table for rejected rows
- Orchestration with Airflow
- Partition the fact table by date; indexes on join keys; columnar storage at scale
- dbt for the transformations
- Revenue here is net (returns included as negatives); a gross version would exclude them
