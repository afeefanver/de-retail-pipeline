\set ON_ERROR_STOP on
\i D:/Storilabs/de-retail-pipeline/sql/00_create_schemas.sql
\! python D:/Storilabs/de-retail-pipeline/python/load_bronze.py
\i D:/Storilabs/de-retail-pipeline/sql/02_silver_orders.sql
\i D:/Storilabs/de-retail-pipeline/sql/03_gold_dim_cutomer.sql
\i D:/Storilabs/de-retail-pipeline/sql/04_gold_dim_product.sql
\i D:/Storilabs/de-retail-pipeline/sql/05_gold_dim_date.sql
\i D:/Storilabs/de-retail-pipeline/sql/06_gold_fct_orders.sql
\i D:/Storilabs/de-retail-pipeline/sql/07_gold_aggregates.sql