DROP TABLE IF EXISTS bronze.raw_orders;

CREATE TABLE bronze.raw_orders (
    order_id          TEXT,
    customer_id       TEXT,
    customer_name     TEXT,
    customer_email    TEXT,
    customer_city     TEXT,
    customer_region   TEXT,
    order_date        TEXT,
    product_category  TEXT,
    product_name      TEXT,
    quantity          TEXT,
    unit_price        TEXT,
    order_total       TEXT,
    _loaded_at        TIMESTAMP DEFAULT now()
);