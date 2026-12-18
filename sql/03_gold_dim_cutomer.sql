DROP TABLE IF EXISTS gold.dim_cutomer;

CREATE TABLE gold.dim_cutomer (
    customer_key         INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id          INT  NOT NULL,
    customer_name        TEXT,
    customer_email       TEXT,
    customer_city        TEXT,
    customer_region      TEXT,
    effective_start_date DATE NOT NULL,
    effective_end_date   DATE NOT NULL,
    is_current           BOOLEAN NOT NULL
);

INSERT INTO gold.dim_cutomer
    (customer_id, customer_name, customer_email, customer_city, customer_region,
     effective_start_date, effective_end_date, is_current)
WITH versions AS (          -- one row per customer per distinct address
    SELECT customer_id, customer_city, customer_region,
           MIN(order_date)     AS first_date,
           MAX(customer_name)  AS customer_name,
           MAX(customer_email) AS customer_email
    FROM silver.orders
    GROUP BY customer_id, customer_city, customer_region
),
ranged AS (                 -- the start of the next version
    SELECT v.*,
           LEAD(first_date) OVER (PARTITION BY customer_id ORDER BY first_date) AS next_start
    FROM versions v
)
SELECT customer_id, customer_name, customer_email, customer_city, customer_region,
       first_date,
       COALESCE(next_start - 1, DATE '9999-12-31'),
       next_start IS NULL
FROM ranged
ORDER BY customer_id, first_date;



-- expect: distinct customers + 1


-- expect: only customer 7, 2 rows, 1 current


-- expect: every customer has exactly 1 current row (no rows returned)


-- customer 7: expect Jasonfort 2025-02-16 -> 2025-07-08 (false), Port Ronaldburgh 2025-07-09 -> 9999-12-31 (true)
