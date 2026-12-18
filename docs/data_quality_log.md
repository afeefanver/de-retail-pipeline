 total_rows | distinct_order_ids
------------+--------------------
        612 |                600

Issue: baseline(distinct rows)
Found: 612 rows, 600 distinct order_ids
Example: none
Decision: Keep Bronze untouched; 12 extra rows are handled in Silver
Reason: Bronze is the audit copy of the CSV, so cleaning there would remove the ability to replay from the original.


 extra_duplicate_rows
----------------------
                   12

Issue: exact duplicates
Found: 12 extra rows
Example: Kevin Shaw , Kevin Shaw
Decision: Drop, keep one copy per group (ROW_NUMBER, rn = 1)
Reason: The same event recorded twice would double its revenue. Only fully identical rows are dropped, so no distinct order is lost.


         format          |  n
-------------------------+-----
 YYYY/MM/DD              | 166
 NN/NN/YYYY (ambiguous?) | 155
 YYYY-MM-DD              | 148
 NN-NN-YYYY              | 143

Issue: Mixed date formats
Found: all format split nearly in 4 parts
Example: 2025/11/21 ; 03/01/2026
Decision: Fix, parse into one DATE column
Reason: Gold needs a real date type for dim_date and the date join. Slash dates are MM/DD/YYYY and dash dates are DD-MM-YYYY (see the ambiguous dates entry for the evidence).


   column_name    | null_or_blank
------------------+---------------
 product_category |             7
 unit_price       |             4
 customer_name    |             4
 customer_email   |             4
 customer_city    |             3

Issue: null or blank
Found: 22 blank values across 5 columns (7/4/4/4/3)
Example: null
Decision: Email stays NULL. City is filled from the same customer's other rows, but only if the customer has one city. Category is filled from the same product, else 'Unknown'. Price is recovered as total / quantity and flagged price_imputed. Name is filled from the same customer_id, else 'Unknown'.
Reason: Email isn't needed for revenue and guessing would create wrong data. A NULL city would create a false SCD2 version for customers 36, 38 and 9, and the single-city rule keeps customer 7's real move intact. Category and name are filled so the rows and their revenue are kept. Price can be derived exactly from the total.


     col     | count
-------------+-------
 quantity    |     0
 unit_price  |     0
 order_total |     0

Issue: Non-numeric text in quantity / unit_price / order_total
Found: 0 rows in each column
Example: none
Decision: None needed, cast directly
Reason: Every non-blank value is a valid number, so the casts are safe.


 count
-------
     5

Issue: Negatice quantity
Found: 5
Example: none
Decision: 
Reason: 


 count
-------
     8

Issue: Wrong Total
Found: 8
Example: none
Decision: 
Reason: 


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

Issue: Inconsistent casing
Found: 6 region rows (NORTH 3, SOUTH 2, WEST 1), 10 category rows (APPAREL 3, BOOKS 1, ELECTRONICS 2, SPORTS 4)
Example: NORTH vs North
Decision: Fix with INITCAP
Reason: Otherwise "North" and "NORTH" split into two groups in every report, and the same customer looks like two regions.


 count
-------
     4

Issue: Blank Customers
Found: 4 rows
Example: customer_name empty for a customer who has a name on other rows
Decision: Fix, fill from the same customer_id on other rows, else 'Unknown'
Reason: customer_id is the real identity, so the name can be recovered safely.


 column_name | has_extra_space
-------------+-----------------
0

Issue: Extra Whitespace
Found: 0 rows in each column
Example: none
Decision: None needed; TRIM kept in the Silver script as a safeguard
Reason: No padded values exist today, but TRIM is cheap and protects future loads.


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

Issue: Customer who moved
Found: Customer 7 is the only real mover. The other 19 rows from the query are casing or NULL-city noise.
Example: Jasonfort/North (7 orders, 2025-02-16 to 2025-05-18), then Port Ronaldburgh/West (10 orders, 2025-07-09 to 2026-04-08)
Decision: Keep both versions in dim_customer (SCD2)
Reason: If the old address were overwritten, past orders would look like they came from the new region and the history would be wrong.



One row in fct_orders = one order line item (one product on one order)

Table	            |             Key            |              Columns
dim_customer (SCD2) |	customer_key             | customer_id, name, email, city, region, effective_start_date, effective_end_date, is_current
dim_product	        |   product_key	             |     product_name, category
dim_date            | 	date_key (e.g. 20260301) |	full_date, day, month, month_name, quarter, year, day_of_week, is_weekend
fct_orders		    |                            |   order_id, customer_key, product_key, date_key, quantity, unit_price, order_total


dim_customer is SC2  -- A customer moved city and region. 



 order_id | customer_id | quantity | unit_price | order_total | is_negative | bad_total
----------+-------------+----------+------------+-------------+-------------+-----------
 1025     | 4           |       -1 |      53.49 |      -53.49 | t           | f
 1289     | 16          |       -3 |     142.46 |     -427.38 | t           | f
 1383     | 30          |       -1 |      90.44 |      -90.44 | t           | f
 1529     | 18          |       -2 |      34.24 |      -68.48 | t           | f
 1553     | 39          |       -5 |      27.96 |     -139.80 | t           | f
 1044     | 9           |        5 |     142.61 |     1453.18 | f           | t
 1197     | 23          |        2 |      54.91 |      171.92 | f           | t
 1303     | 13          |        3 |      21.91 |       99.08 | f           | t
 1328     | 38          |        1 |     194.60 |      422.35 | f           | t
 1456     | 13          |        2 |      92.67 |      309.03 | f           | t
 1498     | 19          |        4 |      96.83 |      951.36 | f           | t
 1520     | 13          |        4 |     128.90 |     1262.30 | f           | t
 1526     | 20          |        4 |      54.14 |      436.13 | f           | t
(13 rows)

Issue: Negative quantity
Found: 5 (orders 1025, 1289, 1383, 1529, 1553); none were duplicated
Example: order 1025: qty -1, price 53.49, total -53.49
Decision: Keep, flag is_negative_qty; Gold treats them as returns
Reason: Every total equals qty x price (negative), so they look like genuine returns. Deleting them would overstate revenue.

Issue: Total does not equal qty x price
Found: 8 (orders 1044, 1197, 1303, 1328, 1456, 1498, 1520, 1526), all positive quantity
Example: order 1044: 5 x 142.61 = 713.05, stored total 1453.18
Decision: Recompute order_total = qty x price, keep order_total_original, flag total_mismatch
Reason: Stored totals aren't a whole-number multiple of price, so we can't tell which field is wrong. We trust qty and price (the source fields), and the flag keeps the evidence.


Issue: Ambiguous dates
Found: 113 of 600 Silver rows (flag date_ambiguous)
Decision: Parse using the convention proven by the other rows: slash = MM/DD/YYYY, dash = DD-MM-YYYY
Reason: In the non-ambiguous rows, values above 12 only ever appear in one position per separator, so each separator uses one consistent convention. The flag lets analysts exclude or review these rows.