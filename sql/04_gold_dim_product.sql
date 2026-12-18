DROP TABLE IF EXISTS gold.dim_product;

CREATE TABLE gold.dim_product (
    product_key      INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_name     TEXT NOT NULL,
    product_category TEXT
);

INSERT INTO gold.dim_product (product_name, product_category)
SELECT DISTINCT product_name, product_category
FROM silver.orders
ORDER BY product_name;