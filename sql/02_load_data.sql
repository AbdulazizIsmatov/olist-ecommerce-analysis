-- =====================================================================
-- Olist E-commerce Analysis | 02 - Load the CSV files
-- Put the 9 Kaggle CSV files in a folder named data/ next to sql/ and run
-- from the repository root:
--     psql -d olist_analysis -f sql/02_load_data.sql
-- (\copy reads files from your machine, so no superuser rights are needed.)
-- Parents are loaded before children because of the foreign keys.
-- =====================================================================

\copy customers                    FROM 'data/olist_customers_dataset.csv'          WITH (FORMAT csv, HEADER true)
\copy geolocation                  FROM 'data/olist_geolocation_dataset.csv'        WITH (FORMAT csv, HEADER true)
\copy sellers                      FROM 'data/olist_sellers_dataset.csv'            WITH (FORMAT csv, HEADER true)
\copy product_category_translation FROM 'data/product_category_name_translation.csv' WITH (FORMAT csv, HEADER true)
\copy products                     FROM 'data/olist_products_dataset.csv'           WITH (FORMAT csv, HEADER true)
\copy orders                       FROM 'data/olist_orders_dataset.csv'             WITH (FORMAT csv, HEADER true)
\copy order_items                  FROM 'data/olist_order_items_dataset.csv'        WITH (FORMAT csv, HEADER true)
\copy order_payments               FROM 'data/olist_order_payments_dataset.csv'     WITH (FORMAT csv, HEADER true)
\copy order_reviews                FROM 'data/olist_order_reviews_dataset.csv'      WITH (FORMAT csv, HEADER true)

-- Quick row-count check (expected: 99,441 orders; 112,650 items; 103,886 payments; 99,224 reviews)
SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM customers
UNION ALL SELECT 'orders',         COUNT(*) FROM orders
UNION ALL SELECT 'order_items',    COUNT(*) FROM order_items
UNION ALL SELECT 'order_payments', COUNT(*) FROM order_payments
UNION ALL SELECT 'order_reviews',  COUNT(*) FROM order_reviews
UNION ALL SELECT 'products',       COUNT(*) FROM products
UNION ALL SELECT 'sellers',        COUNT(*) FROM sellers
UNION ALL SELECT 'geolocation',    COUNT(*) FROM geolocation
UNION ALL SELECT 'product_category_translation', COUNT(*) FROM product_category_translation;
