DROP TABLE IF EXISTS gold.dim_date;

CREATE TABLE gold.dim_date AS
SELECT TO_CHAR(d, 'YYYYMMDD')::int            AS date_key,
       d::date                                AS full_date,
       EXTRACT(DAY FROM d)::int               AS day,
       EXTRACT(MONTH FROM d)::int             AS month,
       TRIM(TO_CHAR(d, 'Month'))              AS month_name,
       EXTRACT(QUARTER FROM d)::int           AS quarter,
       EXTRACT(YEAR FROM d)::int              AS year,
       TRIM(TO_CHAR(d, 'Day'))                AS day_of_week,
       EXTRACT(ISODOW FROM d) IN (6, 7)       AS is_weekend
FROM generate_series(
        (SELECT MIN(order_date) FROM silver.orders),
        (SELECT MAX(order_date) FROM silver.orders),
        INTERVAL '1 day') AS d;

ALTER TABLE gold.dim_date ADD PRIMARY KEY (date_key);