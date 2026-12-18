-- sql/02_silver_orders.sql
-- Bronze -> Silver. Re-runnable: drops and rebuilds silver.orders every time.

DROP TABLE IF EXISTS silver.orders;

CREATE TABLE silver.orders AS
WITH deduped AS (          -- 1. remove exact duplicates (keep one copy)
    SELECT * FROM (
        SELECT r.*,
               ROW_NUMBER() OVER (
                   PARTITION BY order_id, customer_id, customer_name, customer_email,
                                customer_city, customer_region, order_date,
                                product_category, product_name,
                                quantity, unit_price, order_total
                   ORDER BY ctid
               ) AS rn
        FROM bronze.raw_orders r
    ) x
    WHERE rn = 1
),
trimmed AS (               -- 2. TRIM, blanks -> NULL, fix casing
    SELECT
        NULLIF(TRIM(order_id), '')                  AS order_id,
        NULLIF(TRIM(customer_id), '')               AS customer_id,
        NULLIF(TRIM(customer_name), '')             AS customer_name,
        LOWER(NULLIF(TRIM(customer_email), ''))     AS customer_email,
        INITCAP(NULLIF(TRIM(customer_city), ''))    AS customer_city,
        INITCAP(NULLIF(TRIM(customer_region), ''))  AS customer_region,
        NULLIF(TRIM(order_date), '')                AS order_date,
        INITCAP(NULLIF(TRIM(product_category), '')) AS product_category,
        NULLIF(TRIM(product_name), '')              AS product_name,
        NULLIF(TRIM(quantity::text), '')     AS quantity,
        NULLIF(TRIM(unit_price::text), '')   AS unit_price,
        NULLIF(TRIM(order_total::text), '')  AS order_total
    FROM deduped
),
dated AS (                 -- 3. one DATE column
    SELECT t.*,
        CASE
            WHEN order_date ~ '^\d{4}-\d{2}-\d{2}$' THEN TO_DATE(order_date, 'YYYY-MM-DD')
            WHEN order_date ~ '^\d{4}/\d{2}/\d{2}$' THEN TO_DATE(order_date, 'YYYY/MM/DD')
            WHEN order_date ~ '^\d{2}/\d{2}/\d{4}$' THEN TO_DATE(order_date, 'MM/DD/YYYY')  -- slash = month first
            WHEN order_date ~ '^\d{2}-\d{2}-\d{4}$' THEN TO_DATE(order_date, 'DD-MM-YYYY')  -- dash  = day first
        END AS order_date_parsed,
        CASE
            WHEN order_date ~ '^\d{2}[/-]\d{2}[/-]\d{4}$'
            THEN SPLIT_PART(REPLACE(order_date, '-', '/'), '/', 1)::int <= 12
             AND SPLIT_PART(REPLACE(order_date, '-', '/'), '/', 2)::int <= 12
            ELSE false
        END AS date_ambiguous
    FROM trimmed t
),
typed AS (                 -- 4. cast to real types, fill gaps from the same customer / product
    SELECT
        order_id::int                               AS order_id,
        customer_id::int                            AS customer_id,
        COALESCE(customer_name,
                 MAX(customer_name) OVER (PARTITION BY customer_id),
                 'Unknown')                         AS customer_name,
        customer_email,                             -- stays NULL if missing (not needed for revenue)
        COALESCE(
            customer_city,
            CASE WHEN MIN(customer_city) OVER (PARTITION BY customer_id)
                    = MAX(customer_city) OVER (PARTITION BY customer_id)
                 THEN MIN(customer_city) OVER (PARTITION BY customer_id)
            END
        )                                           AS customer_city,   -- filled only if the customer has one city
        customer_region,
        order_date_parsed                           AS order_date,
        date_ambiguous,
        COALESCE(product_category,
                 MAX(product_category) OVER (PARTITION BY product_name),
                 'Unknown')                         AS product_category,
        product_name,
        quantity::int                               AS quantity,
        unit_price::numeric                         AS unit_price,
        order_total::numeric                        AS order_total
    FROM dated
),
checked AS (               -- 5. recover price, recompute total, flags
    SELECT t.*,
        (unit_price IS NULL AND order_total IS NOT NULL AND quantity <> 0) AS price_imputed,
        COALESCE(unit_price,
                 CASE WHEN quantity <> 0 THEN ROUND(order_total / quantity, 2) END) AS unit_price_clean
    FROM typed t
)
SELECT
    order_id,
    customer_id,
    customer_name,
    customer_email,
    customer_city,
    customer_region,
    order_date,
    product_category,
    product_name,
    quantity,
    unit_price_clean                                   AS unit_price,
    order_total                                        AS order_total_original,
    CASE WHEN price_imputed THEN order_total           -- price was derived from the total, so keep the total
         ELSE quantity * unit_price_clean
    END                                                AS order_total,
    COALESCE(NOT price_imputed
             AND ABS(order_total - quantity * unit_price_clean) > 0.01, false) AS total_mismatch,
    price_imputed,
    COALESCE(quantity < 0, false)                      AS is_negative_qty,
    date_ambiguous,
    (unit_price_clean IS NULL OR quantity IS NULL OR order_date IS NULL) AS is_invalid
FROM checked;