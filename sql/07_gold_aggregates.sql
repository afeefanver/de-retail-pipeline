DROP TABLE IF EXISTS gold.agg_daily_revenue_by_region;
CREATE TABLE gold.agg_daily_revenue_by_region AS
SELECT d.full_date,
       c.customer_region AS region,
       SUM(f.order_total)          AS net_revenue,
       COUNT(DISTINCT f.order_id)  AS order_count
FROM gold.fct_orders f
JOIN gold.dim_cutomer c ON c.customer_key = f.customer_key
JOIN gold.dim_date d     ON d.date_key     = f.date_key
GROUP BY d.full_date, c.customer_region;

DROP TABLE IF EXISTS gold.agg_customer_lifetime_value;
CREATE TABLE gold.agg_customer_lifetime_value AS
SELECT c.customer_id,
       SUM(f.order_total)          AS net_spend,
       COUNT(DISTINCT f.order_id)  AS order_count,
       MIN(d.full_date)            AS first_order,
       MAX(d.full_date)            AS last_order
FROM gold.fct_orders f
JOIN gold.dim_cutomer c ON c.customer_key = f.customer_key
JOIN gold.dim_date d     ON d.date_key     = f.date_key
GROUP BY c.customer_id;


