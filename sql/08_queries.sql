-- 1. Ranking: customers by spend within region
SELECT region, customer_id, total_spend,
       RANK() OVER (PARTITION BY region ORDER BY total_spend DESC) AS spend_rank
FROM (
    SELECT c.customer_region AS region, c.customer_id, SUM(f.order_total) AS total_spend
    FROM gold.fct_orders f
    JOIN gold.dim_customer c ON c.customer_key = f.customer_key
    GROUP BY c.customer_region, c.customer_id
) s
ORDER BY region, spend_rank;

-- 2. Running total of daily revenue
SELECT full_date, daily_revenue,
       SUM(daily_revenue) OVER (ORDER BY full_date) AS running_total
FROM (
    SELECT d.full_date, SUM(f.order_total) AS daily_revenue
    FROM gold.fct_orders f
    JOIN gold.dim_date d ON d.date_key = f.date_key
    GROUP BY d.full_date
) t
ORDER BY full_date;

-- 3. EXPLAIN ANALYZE on the ranking query
EXPLAIN ANALYZE
SELECT region, customer_id, total_spend,
       RANK() OVER (PARTITION BY region ORDER BY total_spend DESC)
FROM (
    SELECT c.customer_region AS region, c.customer_id, SUM(f.order_total) AS total_spend
    FROM gold.fct_orders f
    JOIN gold.dim_customer c ON c.customer_key = f.customer_key
    GROUP BY c.customer_region, c.customer_id
) s;