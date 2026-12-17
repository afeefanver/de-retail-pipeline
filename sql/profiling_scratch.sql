-- Baseline
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT order_id) AS distinct_order_ids
FROM bronze.raw_orders;

-- duplicates
SELECT COALESCE(SUM(c - 1), 0) AS extra_duplicate_rows
FROM (
    SELECT COUNT(*) AS c
    FROM bronze.raw_orders
    GROUP BY order_id, customer_id, customer_name, customer_email, customer_city,
             customer_region, order_date, product_category, product_name,
             quantity, unit_price, order_total
    HAVING COUNT(*) > 1
) t;

--date formats
SELECT CASE
         WHEN order_date ~ '^\d{4}-\d{2}-\d{2}$' THEN 'YYYY-MM-DD'
         WHEN order_date ~ '^\d{4}/\d{2}/\d{2}$' THEN 'YYYY/MM/DD'
         WHEN order_date ~ '^\d{2}/\d{2}/\d{4}$' THEN 'NN/NN/YYYY (ambiguous?)'
         WHEN order_date ~ '^\d{2}-\d{2}-\d{4}$' THEN 'NN-NN-YYYY'
         WHEN order_date IS NULL OR TRIM(order_date) = '' THEN 'blank'
         ELSE 'OTHER'
       END AS format, COUNT(*) AS n
FROM bronze.raw_orders
GROUP BY 1 ORDER BY n DESC;

--nulls and blank
SELECT key AS column_name, COUNT(*) AS null_or_blank
FROM bronze.raw_orders r,
     LATERAL jsonb_each_text(to_jsonb(r)) AS kv(key, value)
WHERE key <> '_loaded_at'
  AND (value IS NULL OR TRIM(value) = '')
GROUP BY key
ORDER BY null_or_blank DESC;

-- non numeric text in no clmns
SELECT 'quantity' AS col, COUNT(*)
FROM bronze.raw_orders
WHERE TRIM(quantity::TEXT) <> ''
  AND quantity::TEXT !~ '^-?\d+$'

UNION ALL

SELECT 'unit_price', COUNT(*)
FROM bronze.raw_orders
WHERE TRIM(unit_price::TEXT) <> ''
  AND unit_price::TEXT !~ '^-?\d+(\.\d+)?$'

UNION ALL

SELECT 'order_total', COUNT(*)
FROM bronze.raw_orders
WHERE TRIM(order_total::TEXT) <> ''
  AND order_total::TEXT !~ '^-?\d+(\.\d+)?$';

-- negative quantity
SELECT COUNT(*) FROM bronze.raw_orders
WHERE quantity ~ '^-?\d+$' AND quantity::int < 0;

-- wrong totals
SELECT COUNT(*) FROM bronze.raw_orders
WHERE quantity   ~ '^-?\d+$'
  AND unit_price ~ '^-?\d+(\.\d+)?$'
  AND order_total ~ '^-?\d+(\.\d+)?$'
  AND ABS(order_total::numeric - quantity::int * unit_price::numeric) > 0.01;

 -- case problems
 SELECT customer_region, COUNT(*) FROM bronze.raw_orders GROUP BY 1 ORDER BY 1;
SELECT product_category, COUNT(*) FROM bronze.raw_orders GROUP BY 1 ORDER BY 1;

-- blank customers
SELECT COUNT(*) FROM bronze.raw_orders
WHERE customer_name IS NULL OR TRIM(customer_name) = '';

-- extra whitespace
SELECT key AS column_name, COUNT(*) AS has_extra_space
FROM bronze.raw_orders r,
     LATERAL jsonb_each_text(to_jsonb(r)) AS kv(key, value)
WHERE key <> '_loaded_at' AND value <> TRIM(value)
GROUP BY key
ORDER BY 2 DESC;

-- churn
SELECT customer_id, customer_city, customer_region, COUNT(*) AS orders,
       MIN(order_date) AS earliest_text_date
FROM bronze.raw_orders
WHERE customer_id IN (
    SELECT customer_id
    FROM bronze.raw_orders
    GROUP BY customer_id
    HAVING COUNT(DISTINCT (customer_city, customer_region)) > 1
)
ORDER BY 1;

-- customer who moved
SELECT customer_id, customer_city, customer_region,
       COUNT(*) AS orders,
       MIN(order_date) AS earliest_text_date
FROM bronze.raw_orders
WHERE customer_id IN (
    SELECT customer_id
    FROM bronze.raw_orders
    GROUP BY customer_id
    HAVING COUNT(DISTINCT (customer_city, customer_region)) > 1
)
GROUP BY customer_id, customer_city, customer_region
ORDER BY customer_id, earliest_text_date;