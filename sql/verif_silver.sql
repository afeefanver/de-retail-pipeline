-- expect 612 / 600
SELECT (SELECT COUNT(*) FROM bronze.raw_orders) AS bronze_rows,
       (SELECT COUNT(*) FROM silver.orders)     AS silver_rows;

-- expect: mismatches 8, negatives 5, prices_recovered 4, invalid 0
SELECT COUNT(*) FILTER (WHERE total_mismatch)  AS mismatches,
       COUNT(*) FILTER (WHERE is_negative_qty) AS negatives,
       COUNT(*) FILTER (WHERE price_imputed)   AS prices_recovered,
       COUNT(*) FILTER (WHERE date_ambiguous)  AS ambiguous_dates,
       COUNT(*) FILTER (WHERE is_invalid)      AS invalid_rows
FROM silver.orders;

-- expect: only customer 7
SELECT customer_id FROM silver.orders
GROUP BY 1 HAVING COUNT(DISTINCT (customer_city, customer_region)) > 1;

-- expect: no rows (order_id unique)
SELECT order_id FROM silver.orders GROUP BY 1 HAVING COUNT(*) > 1;

-- customer 7 timeline
SELECT customer_city, customer_region, MIN(order_date) AS first_order,
       MAX(order_date) AS last_order, COUNT(*) AS orders
FROM silver.orders WHERE customer_id = 7
GROUP BY 1, 2 ORDER BY first_order;

-- no unexpected values
SELECT DISTINCT customer_region  FROM silver.orders ORDER BY 1;
SELECT DISTINCT product_category FROM silver.orders ORDER BY 1;

-- no null dates
SELECT COUNT(*) FROM silver.orders WHERE order_date IS NULL;