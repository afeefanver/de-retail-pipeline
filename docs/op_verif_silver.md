retail_dw=# SELECT (SELECT COUNT(*) FROM bronze.raw_orders) AS bronze_rows,
retail_dw-#        (SELECT COUNT(*) FROM silver.orders)     AS silver_rows;
 bronze_rows | silver_rows
-------------+-------------
         612 |         600
(1 row)


retail_dw=# SELECT COUNT(*) FILTER (WHERE total_mismatch)  AS mismatches,
retail_dw-#        COUNT(*) FILTER (WHERE is_negative_qty) AS negatives,
retail_dw-#        COUNT(*) FILTER (WHERE price_imputed)   AS prices_recovered,
retail_dw-#        COUNT(*) FILTER (WHERE date_ambiguous)  AS ambiguous_dates,
retail_dw-#        COUNT(*) FILTER (WHERE is_invalid)      AS invalid_rows
retail_dw-# FROM silver.orders;
 mismatches | negatives | prices_recovered | ambiguous_dates | invalid_rows
------------+-----------+------------------+-----------------+--------------
          8 |         5 |                4 |             113 |            0
(1 row)

retail_dw=# SELECT customer_id FROM silver.orders
retail_dw-# GROUP BY 1 HAVING COUNT(DISTINCT (customer_city, customer_region)) > 1;
 customer_id
-------------
           7
(1 row)


retail_dw=# SELECT order_id FROM silver.orders GROUP BY 1 HAVING COUNT(*) > 1;
 order_id
----------
(0 rows)


retail_dw=# -- customer 7 timeline
retail_dw=# SELECT customer_city, customer_region, MIN(order_date) AS first_order,
retail_dw-#        MAX(order_date) AS last_order, COUNT(*) AS orders
retail_dw-# FROM silver.orders WHERE customer_id = 7
retail_dw-# GROUP BY 1, 2 ORDER BY first_order;
  customer_city   | customer_region | first_order | last_order | orders
------------------+-----------------+-------------+------------+--------
 Jasonfort        | North           | 2025-02-16  | 2025-05-18 |      7
 Port Ronaldburgh | West            | 2025-07-09  | 2026-04-08 |     10
(2 rows)

retail_dw=# SELECT DISTINCT customer_region  FROM silver.orders ORDER BY 1;
 customer_region
-----------------
 Central
 East
 North
 South
 West
(5 rows)


retail_dw=# SELECT DISTINCT product_category FROM silver.orders ORDER BY 1;
 product_category
------------------
 Apparel
 Books
 Electronics
 Home & Kitchen
 Sports
 Toys
(6 rows)


retail_dw=# SELECT COUNT(*) FROM silver.orders WHERE order_date IS NULL;
 count
-------
     0
(1 row)


retail_dw=#


