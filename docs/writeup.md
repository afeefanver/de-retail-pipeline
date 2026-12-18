# Retail Sales Pipeline: Write-up

## 1. Overview
This pipeline takes one messy retail CSV (612 rows) through three PostgreSQL layers: Bronze (raw copy), Silver (cleaned, typed, deduplicated) and Gold (a star schema plus aggregates). I profiled the data first and logged every issue before fixing anything. All scripts are re-runnable, and the whole warehouse rebuilds with `sql/run_all.sql`.

## 2. ERD and grain
![ERD](docs/erd.png)

Grain: one row in `fct_orders` = one order line item (one product on one order). `order_id` is unique after cleaning (600 rows, 600 distinct ids).

## 3. Why Bronze / Silver / Gold
- **Bronze:** every column is TEXT and nothing is cleaned. The CSV has mixed dates and blanks, and a typed load could fail or silently change values. Bronze is my audit trail, so I can always replay from it.
- **Silver:** one trustworthy row per fact, with real types and quality flags.
- **Gold:** a star schema with surrogate keys, so analysts can write simple, fast joins.

## 4. Data quality
| Issue | Found | Decision | Reason |
|---|---|---|---|
| Exact duplicates | 12 extra rows | Drop, keep one | The same event twice would double revenue |
| Mixed date formats | 4 formats | Parse to one DATE: slash = MM/DD/YYYY, dash = DD-MM-YYYY | Gold needs a real date type |
| Ambiguous dates | 113 rows | Parsed by the same rule, flagged `date_ambiguous` | Both parts are 12 or less, so the rule can't be checked on these rows alone |
| Blank values | 22 across 5 columns | Email stays NULL; city, name and category filled from the same customer or product; price recovered as total / quantity and flagged | Keeps rows and revenue without inventing data |
| Negative quantity | 5 | Keep, flag `is_negative_qty` | Totals equal qty × price, so they look like genuine returns |
| Total ≠ qty × price | 8 | Recompute, keep `order_total_original`, flag `total_mismatch` | I can't tell which field is wrong, so I trust quantity and price, the source fields |
| Inconsistent casing | 6 region rows, 10 category rows | INITCAP | Otherwise one customer looks like two regions and groups split |
| Blank customer names | 4 | Fill from same customer_id, else 'Unknown' | customer_id is the real identity |
| Non-numeric text, whitespace | 0 | None needed | TRIM is kept as a safeguard |

Row accounting: 612 Bronze − 12 duplicates = 600 Silver = 600 fact rows.

Limitation: the date rule assumes each separator keeps one convention across the file. It is proven by rows where one part is above 12, but not provable for the 113 ambiguous rows.

## 5. SCD Type 2
Customer 7 is the only customer who moved. The Customer ordered from Jasonfort/North between 2025-02-16 and 2025-05-18, then from Port Ronaldburgh/West from 2025-07-09. `dim_customer` keeps both versions with effective dates and an `is_current` flag, so it has 41 rows for 40 customers. `fct_orders` joins each order to the customer version that was valid on the order date. Old orders therefore stay with North (7 orders) and new ones with West (10 orders). Joining on `customer_id` alone would duplicate rows or rewrite history.

## 6. Performance note
EXPLAIN ANALYZE on the ranking query shows a Seq Scan on fct_orders (600 rows) and a
Seq Scan on the 41-row customer dimension, joined with a Hash Join. With this few rows a
sequential scan is cheaper than an index, so it is the right plan. Most of the 2.4 ms
execution time is the join and aggregation; the scans take under 0.1 ms. The estimate for
fct_orders was exact (600 vs 600), but the planner estimated 470 rows for the dimension
instead of 41 because the tables had not been analyzed after the rebuild; running ANALYZE
fixes that. At 100M rows I would index the join keys (customer_key, product_key, date_key)
and the date, partition fct_orders by date, pre-aggregate common queries (the agg tables
already do this), use columnar storage or a warehouse engine, and avoid SELECT *.

## 7. Rebuild test
I dropped all schemas and reran scripts 00 to 07 from scratch. Counts were identical on repeat runs: Bronze 612, Silver 600, dim_customer 41, dim_product 30, dim_date 515, fct_orders 600, agg_daily 531, agg_clv 40. Silver and every Gold script start with DROP, so repeated runs give the same result.

## 8. Correctness checks
- `fct_orders` rows equal Silver rows, with no NULL keys
- One current row per customer in `dim_customer`
- The fact total, daily aggregate total and lifetime value total all match
- Every region has a rank 1, and the last running total equals total revenue

Revenue is **net**: the 5 returns are included as negative amounts. Gross revenue would exclude rows where `is_negative_qty` is true.

## 9. What I'd do differently
- Incremental loads instead of full rebuilds
- Automated data quality tests, and a quarantine table for rejected rows
- Orchestration with Airflow
- Partition the fact table by date, with indexes on join keys, and use columnar storage at scale
- dbt for the transformations and tests