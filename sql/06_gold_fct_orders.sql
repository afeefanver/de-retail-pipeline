DROP TABLE IF EXISTS gold.fct_orders;

CREATE TABLE gold.fct_orders AS
SELECT o.order_id,
       c.customer_key,
       p.product_key,
       TO_CHAR(o.order_date, 'YYYYMMDD')::int AS date_key,
       o.quantity,
       o.unit_price,
       o.order_total,
       o.order_total_original,
       o.total_mismatch,
       o.is_negative_qty,
       o.price_imputed,
       o.date_ambiguous
FROM silver.orders o
LEFT JOIN gold.dim_customer c
       ON c.customer_id = o.customer_id
      AND o.order_date BETWEEN c.effective_start_date AND c.effective_end_date   -- the SCD2 join
LEFT JOIN gold.dim_product p
       ON p.product_name = o.product_name;



-- expect 600 = 600

-- expect 0, 0, 0

-- order_id still unique

-- the SCD2 proof: customer 7's orders split across the two keys (expect 7 and 10)
