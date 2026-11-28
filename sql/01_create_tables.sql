-- =====================================================================
-- Olist E-commerce Analysis | 01 - Schema
-- Database: olist_analysis (PostgreSQL 14+)
-- Creates the 9 Olist tables with primary and foreign keys.
-- Run:  psql -d olist_analysis -f sql/01_create_tables.sql
-- =====================================================================

DROP TABLE IF EXISTS order_reviews, order_payments, order_items, orders,
                     products, product_category_translation, sellers,
                     customers, geolocation CASCADE;

CREATE TABLE customers (
    customer_id               VARCHAR(32) PRIMARY KEY,   -- one row per order-customer
    customer_unique_id        VARCHAR(32) NOT NULL,      -- the real person
    customer_zip_code_prefix  VARCHAR(5),
    customer_city             VARCHAR(100),
    customer_state            CHAR(2)
);

CREATE TABLE geolocation (
    geolocation_zip_code_prefix  VARCHAR(5),
    geolocation_lat              DOUBLE PRECISION,
    geolocation_lng              DOUBLE PRECISION,
    geolocation_city             VARCHAR(100),
    geolocation_state            CHAR(2)
);

CREATE TABLE sellers (
    seller_id               VARCHAR(32) PRIMARY KEY,
    seller_zip_code_prefix  VARCHAR(5),
    seller_city             VARCHAR(100),
    seller_state            CHAR(2)
);

CREATE TABLE product_category_translation (
    product_category_name          VARCHAR(100) PRIMARY KEY,
    product_category_name_english  VARCHAR(100)
);

CREATE TABLE products (
    product_id                  VARCHAR(32) PRIMARY KEY,
    product_category_name       VARCHAR(100),
    product_name_lenght         INT,          -- original (misspelled) column names kept
    product_description_lenght  INT,
    product_photos_qty          INT,
    product_weight_g            INT,
    product_length_cm           INT,
    product_height_cm           INT,
    product_width_cm            INT
);

CREATE TABLE orders (
    order_id                       VARCHAR(32) PRIMARY KEY,
    customer_id                    VARCHAR(32) NOT NULL REFERENCES customers (customer_id),
    order_status                   VARCHAR(20) NOT NULL,
    order_purchase_timestamp       TIMESTAMP   NOT NULL,
    order_approved_at              TIMESTAMP,
    order_delivered_carrier_date   TIMESTAMP,
    order_delivered_customer_date  TIMESTAMP,
    order_estimated_delivery_date  TIMESTAMP
);

CREATE TABLE order_items (
    order_id             VARCHAR(32) NOT NULL REFERENCES orders (order_id),
    order_item_id        INT         NOT NULL,
    product_id           VARCHAR(32) NOT NULL REFERENCES products (product_id),
    seller_id            VARCHAR(32) NOT NULL REFERENCES sellers (seller_id),
    shipping_limit_date  TIMESTAMP,
    price                NUMERIC(10, 2),
    freight_value        NUMERIC(10, 2),
    PRIMARY KEY (order_id, order_item_id)
);

CREATE TABLE order_payments (
    order_id              VARCHAR(32) NOT NULL REFERENCES orders (order_id),
    payment_sequential    INT         NOT NULL,
    payment_type          VARCHAR(20),
    payment_installments  INT,
    payment_value         NUMERIC(10, 2),
    PRIMARY KEY (order_id, payment_sequential)
);

-- review_id is NOT unique in the raw data (same review attached to several orders),
-- so the key is (review_id, order_id).
CREATE TABLE order_reviews (
    review_id                VARCHAR(32) NOT NULL,
    order_id                 VARCHAR(32) NOT NULL REFERENCES orders (order_id),
    review_score             INT CHECK (review_score BETWEEN 1 AND 5),
    review_comment_title     TEXT,
    review_comment_message   TEXT,
    review_creation_date     TIMESTAMP,
    review_answer_timestamp  TIMESTAMP,
    PRIMARY KEY (review_id, order_id)
);

-- Helpful indexes for the analysis queries
CREATE INDEX idx_customers_unique  ON customers (customer_unique_id);
CREATE INDEX idx_orders_customer   ON orders (customer_id);
CREATE INDEX idx_orders_purchase   ON orders (order_purchase_timestamp);
CREATE INDEX idx_items_product     ON order_items (product_id);
CREATE INDEX idx_items_seller      ON order_items (seller_id);
CREATE INDEX idx_reviews_order     ON order_reviews (order_id);
CREATE INDEX idx_geo_zip           ON geolocation (geolocation_zip_code_prefix);
