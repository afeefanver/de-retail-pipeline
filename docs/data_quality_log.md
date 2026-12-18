 total_rows | distinct_order_ids
------------+--------------------
        612 |                600

Issue: baseline(distinct rows)
Found: 0 rows in each column
Example: none
Decision: (fill in Day 3)
Reason: (fill in Day 3)


 extra_duplicate_rows
----------------------
                   12

Issue: exact duplicates
Found: 12 rows in each column
Example: Kevin Shaw , Kevin Shaw
Decision: (fill in Day 3)
Reason: (fill in Day 3)


         format          |  n
-------------------------+-----
 YYYY/MM/DD              | 166
 NN/NN/YYYY (ambiguous?) | 155
 YYYY-MM-DD              | 148
 NN-NN-YYYY              | 143

Issue: Mixed date formats
Found: all format split nearly in 4 parts
Example: 2025/11/21 ; 03/01/2026
Decision: (fill in Day 3)
Reason: (fill in Day 3)


   column_name    | null_or_blank
------------------+---------------
 product_category |             7
 unit_price       |             4
 customer_name    |             4
 customer_email   |             4
 customer_city    |             3

Issue: null or blank
Found: 22 rows in each column
Example: null
Decision: (fill in Day 3)
Reason: (fill in Day 3)


     col     | count
-------------+-------
 quantity    |     0
 unit_price  |     0
 order_total |     0

Issue: Non-numeric text in quantity / unit_price / order_total
Found: 0 rows in each column
Example: none
Decision: (fill in Day 3)
Reason: (fill in Day 3)


 count
-------
     5

Issue: Negatice quantity
Found: 0 rows in each column
Example: none
Decision: (fill in Day 3)
Reason: (fill in Day 3)


 count
-------
     8

Issue: Wrong Total
Found: 0 rows in each column
Example: none
Decision: (fill in Day 3)
Reason: (fill in Day 3)


retail_dw=# SELECT customer_region, COUNT(*) FROM bronze.raw_orders GROUP BY 1 ORDER BY 1;
 customer_region | count
-----------------+-------
 Central         |    98
 East            |    89
 North           |   182
 NORTH           |     3
 South           |   156
 SOUTH           |     2
 West            |    81
 WEST            |     1
(8 rows)

retail_dw=# SELECT product_category, COUNT(*) FROM bronze.raw_orders GROUP BY 1 ORDER BY 1;
 product_category | count
------------------+-------
 Apparel          |    95
 APPAREL          |     3
 Books            |   104
 BOOKS            |     1
 Electronics      |    97
 ELECTRONICS      |     2
 Home & Kitchen   |    90
 Sports           |    92
 SPORTS           |     4
 Toys             |   117
                  |     7

Issue: Case problem
Found: almost every rows in each column
Example: none
Decision: (fill in Day 3)
Reason: (fill in Day 3)


 count
-------
     4

Found: almost every rows in each column
Example: none
Decision: (fill in Day 3)
Reason: (fill in Day 3)


 column_name | has_extra_space
-------------+-----------------
0

Found: 0 rows in each column
Example: none
Decision: (fill in Day 3)
Reason: (fill in Day 3)


 customer_id |  customer_city   | customer_region | orders | earliest_text_date
-------------+------------------+-----------------+--------+--------------------
 19          | North Deniseside | North           |     21 | 04-01-2026
 19          | North Deniseside | NORTH           |      1 | 2026/01/27
 21          | New Jillton      | South           |     14 | 01/17/2025
 21          | New Jillton      | SOUTH           |      1 | 2026-03-23
 25          | Cherylhaven      | West            |     18 | 02/20/2025
 25          | Cherylhaven      | WEST            |      1 | 03/06/2026
 36          | South Elizabeth  | North           |     18 | 02/03/2026
 36          |                  | North           |      1 | 05/24/2026
 37          | Jasonshire       | North           |     23 | 02/03/2025
 37          | Jasonshire       | NORTH           |      1 | 2025-04-13
 38          | Lake Christopher | West            |     13 | 05-04-2026
 38          |                  | West            |      1 | 29-01-2026
 39          | North Brandon    | North           |     16 | 02/11/2025
 39          | North Brandon    | NORTH           |      1 | 2025/08/20
 6           | Lake Mark        | South           |     22 | 01/19/2026
 6           | Lake Mark        | SOUTH           |      1 | 2025/11/14
 7           | Port Ronaldburgh | West            |     10 | 01/17/2026
 7           | Jasonfort        | North           |      7 | 02/16/2025
 9           | Carlsonfurt      | North           |     15 | 01/06/2025
 9           |                  | North           |      1 | 2026/04/26

Found: 20 rows in each column
Example: none
Decision: (fill in Day 3)
Reason: (fill in Day 3)



One row in fct_orders = one order line item (one product on one order)

Table	            |             Key            |              Columns
dim_customer (SCD2) |	customer_key             | customer_id, name, email, city, region, effective_start_date, effective_end_date, is_current
dim_product	        |   product_key	             |     product_name, category
dim_date            | 	date_key (e.g. 20260301) |	full_date, day, month, month_name, quarter, year, day_of_week, is_weekend
fct_orders		    |                            |   order_id, customer_key, product_key, date_key, quantity, unit_price, order_total


dim_customer is SC2  -- A customer moved city and region. 

