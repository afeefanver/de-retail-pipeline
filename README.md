# Retail Sales Pipeline (Bronze → Silver → Gold)

A PostgreSQL warehouse built from `data/raw_orders.csv` (612 raw rows). Transformations are in SQL; Python is used only to load the CSV.

## Requirements
- PostgreSQL with a database named `retail_dw`
- Python 3 with `psycopg2-binary`

## How to run
1. Put your database password in `python/load_bronze.py`.
2. From the project folder:

       psql -U postgres -d retail_dw -f sql/run_all.sql

The runner drops and rebuilds all three schemas, so it is safe to run repeatedly.
`sql/08_queries.sql` (ranking, running total, EXPLAIN ANALYZE) is run separately.

## Scripts
| Script | Purpose |
|---|---|
| 00_create_schemas.sql | Drops and creates bronze, silver, gold |
| 01_bronze_load.sql | Creates all-TEXT `bronze.raw_orders` (run by load_bronze.py) |
| python/load_bronze.py | Loads the CSV untouched |
| 02_silver_orders.sql | Dedupes, cleans, types, flags |
| 03_gold_dim_customer.sql | dim_customer with SCD Type 2 |
| 04_gold_dim_product.sql | dim_product |
| 05_gold_dim_date.sql | dim_date |
| 06_gold_fct_orders.sql | fct_orders (surrogate keys, SCD2 date join) |
| 07_gold_aggregates.sql | Daily revenue by region, customer lifetime value |
| 08_queries.sql | Ranking, running total, EXPLAIN ANALYZE |

## Expected row counts after a rebuild
| Table | Rows |
|---|---|
| bronze.raw_orders | 612 |
| silver.orders | 600 |
| gold.dim_customer | 41 |
| gold.dim_product | 30 |
| gold.dim_date | 515 |
| gold.fct_orders | 600 |
| gold.agg_daily_revenue_by_region | 531 |
| gold.agg_customer_lifetime_value | 40 |

## Docs
- `docs/erd.png`: star schema diagram
- `docs/data_quality_log.md`: every issue with count, decision and reason
- `docs/writeup.md`: design and decisions
