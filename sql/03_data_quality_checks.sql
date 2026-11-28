-- =====================================================================
-- Olist E-commerce Analysis | 03 - Data quality checks
-- What was checked before building the report, and why it matters.
-- =====================================================================

-- 1. Date coverage: the first and last months are almost empty.
--    -> The report is scoped to Jan 2017 - Aug 2018 (20 full months).
SELECT TO_CHAR(order_purchase_timestamp, 'YYYY-MM') AS purchase_month,
       COUNT(*)                                     AS orders
FROM orders
GROUP BY 1
ORDER BY 1;

-- 2. Order status mix. Canceled and unavailable orders are excluded from revenue.
SELECT order_status,
       COUNT(*)                                            AS orders,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)  AS pct
FROM orders
GROUP BY order_status
ORDER BY orders DESC;

-- 3. Missing timestamps by status (delivery KPIs only use delivered orders with a delivery date).
SELECT order_status,
       COUNT(*) FILTER (WHERE order_approved_at IS NULL)             AS no_approval,
       COUNT(*) FILTER (WHERE order_delivered_carrier_date IS NULL)  AS no_carrier_date,
       COUNT(*) FILTER (WHERE order_delivered_customer_date IS NULL) AS no_delivery_date
FROM orders
GROUP BY order_status
ORDER BY order_status;

-- 4. Impossible timelines (carrier pick-up before approval, delivery before purchase).
SELECT COUNT(*) FILTER (WHERE order_delivered_carrier_date < order_approved_at)      AS carrier_before_approval,
       COUNT(*) FILTER (WHERE order_delivered_customer_date < order_purchase_timestamp) AS delivered_before_purchase
FROM orders;

-- 5. customer_id vs customer_unique_id: each order gets a new customer_id,
--    so repeat buyers must be counted with customer_unique_id.
SELECT COUNT(DISTINCT customer_id)        AS customer_ids,
       COUNT(DISTINCT customer_unique_id) AS real_customers
FROM customers;

-- 6. Duplicate review ids (one review attached to several orders).
SELECT COUNT(*) AS review_rows,
       COUNT(DISTINCT review_id) AS distinct_review_ids,
       COUNT(DISTINCT order_id)  AS orders_with_review
FROM order_reviews;

-- 7. Orders with more than one review.
SELECT COUNT(*) AS orders_with_multiple_reviews
FROM (SELECT order_id FROM order_reviews GROUP BY order_id HAVING COUNT(*) > 1) t;

-- 8. Products without a category, and categories missing an English name.
SELECT COUNT(*) FILTER (WHERE p.product_category_name IS NULL)                  AS products_without_category,
       COUNT(DISTINCT p.product_category_name)
           FILTER (WHERE p.product_category_name IS NOT NULL
                     AND t.product_category_name IS NULL)                       AS categories_without_translation
FROM products p
LEFT JOIN product_category_translation t USING (product_category_name);

-- 9. Payment rows with zero value or zero installments.
SELECT payment_type,
       COUNT(*) FILTER (WHERE payment_value = 0)        AS zero_value_rows,
       COUNT(*) FILTER (WHERE payment_installments = 0) AS zero_installment_rows
FROM order_payments
GROUP BY payment_type
ORDER BY payment_type;

-- 10. Orders with no items (almost all are unavailable or canceled).
SELECT o.order_status, COUNT(*) AS orders_without_items
FROM orders o
LEFT JOIN order_items i USING (order_id)
WHERE i.order_id IS NULL
GROUP BY o.order_status
ORDER BY 2 DESC;
