-- =====================================================================
-- Olist E-commerce Analysis | 04 - Business questions
-- Scope for every query: purchases from 2017-01-01 to 2018-08-31.
-- "Valid" orders = not canceled and not unavailable (same rule as the report).
-- Amounts are in Brazilian Real (R$). Revenue = item price, excluding freight.
-- =====================================================================

-- Reusable scoped view of orders
CREATE OR REPLACE VIEW v_orders AS
SELECT o.*,
       c.customer_unique_id,
       c.customer_state,
       DATE_TRUNC('month', o.order_purchase_timestamp)::date AS purchase_month,
       o.order_status NOT IN ('canceled', 'unavailable')      AS is_valid
FROM orders o
JOIN customers c USING (customer_id)
WHERE o.order_purchase_timestamp >= DATE '2017-01-01'
  AND o.order_purchase_timestamp <  DATE '2018-09-01';

-- Delivered orders with their delivery timings, in days
CREATE OR REPLACE VIEW v_deliveries AS
SELECT order_id, customer_unique_id, customer_state, purchase_month,
       EXTRACT(EPOCH FROM order_delivered_customer_date - order_purchase_timestamp) / 86400.0 AS delivery_days,
       EXTRACT(EPOCH FROM order_estimated_delivery_date - order_purchase_timestamp) / 86400.0 AS promised_days,
       EXTRACT(EPOCH FROM order_approved_at - order_purchase_timestamp)             / 86400.0 AS approval_days,
       EXTRACT(EPOCH FROM order_delivered_carrier_date - order_approved_at)         / 86400.0 AS seller_handling_days,
       EXTRACT(EPOCH FROM order_delivered_customer_date - order_delivered_carrier_date) / 86400.0 AS carrier_days,
       EXTRACT(EPOCH FROM order_delivered_customer_date - order_estimated_delivery_date) / 86400.0 AS days_late,
       order_delivered_customer_date > order_estimated_delivery_date                AS is_late
FROM v_orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL;


-- ---------------------------------------------------------------------
-- SALES
-- ---------------------------------------------------------------------

-- Q1. What are total revenue, orders and average order value (AOV)?
SELECT ROUND(SUM(i.price), 2)                                 AS revenue,
       COUNT(DISTINCT o.order_id)                             AS orders,
       ROUND(SUM(i.price) / COUNT(DISTINCT o.order_id), 2)    AS aov,
       ROUND(SUM(i.freight_value) / SUM(i.price) * 100, 1)    AS freight_pct_of_revenue
FROM v_orders o
JOIN order_items i USING (order_id)
WHERE o.is_valid;

-- Q2. How did revenue develop month by month, and what was the month-over-month growth?
WITH monthly AS (
    SELECT o.purchase_month, SUM(i.price) AS revenue, COUNT(DISTINCT o.order_id) AS orders
    FROM v_orders o
    JOIN order_items i USING (order_id)
    WHERE o.is_valid
    GROUP BY o.purchase_month
)
SELECT purchase_month,
       ROUND(revenue, 0) AS revenue,
       orders,
       ROUND(100 * (revenue / LAG(revenue) OVER (ORDER BY purchase_month) - 1), 1) AS mom_growth_pct
FROM monthly
ORDER BY purchase_month;

-- Q3. How much did Jan-Aug 2018 grow versus Jan-Aug 2017?
SELECT ROUND(100 * (SUM(i.price) FILTER (WHERE o.purchase_month >= DATE '2018-01-01')
                  / SUM(i.price) FILTER (WHERE o.purchase_month <  DATE '2017-09-01') - 1), 1) AS yoy_growth_pct
FROM v_orders o
JOIN order_items i USING (order_id)
WHERE o.is_valid
  AND (o.purchase_month < DATE '2017-09-01' OR o.purchase_month >= DATE '2018-01-01');

-- Q4. Which categories drive revenue, and how concentrated is it (running share)?
WITH cat AS (
    SELECT COALESCE(t.product_category_name_english, p.product_category_name, '(unknown)') AS category,
           SUM(i.price) AS revenue,
           COUNT(DISTINCT i.order_id) AS orders
    FROM v_orders o
    JOIN order_items i USING (order_id)
    JOIN products p USING (product_id)
    LEFT JOIN product_category_translation t USING (product_category_name)
    WHERE o.is_valid
    GROUP BY 1
)
SELECT category,
       ROUND(revenue, 0) AS revenue,
       orders,
       ROUND(100 * revenue / SUM(revenue) OVER (), 1)                                    AS revenue_share_pct,
       ROUND(100 * SUM(revenue) OVER (ORDER BY revenue DESC) / SUM(revenue) OVER (), 1)  AS running_share_pct
FROM cat
ORDER BY revenue DESC
LIMIT 15;


-- ---------------------------------------------------------------------
-- CUSTOMERS & RETENTION
-- ---------------------------------------------------------------------

-- Q5. How many customers bought once, twice, 3+ times?
WITH per_customer AS (
    SELECT customer_unique_id, COUNT(DISTINCT order_id) AS orders
    FROM v_orders
    WHERE order_status = 'delivered'
    GROUP BY customer_unique_id
)
SELECT CASE WHEN orders = 1 THEN '1 order' WHEN orders = 2 THEN '2 orders' ELSE '3+ orders' END AS bucket,
       COUNT(*)                                            AS customers,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)  AS pct
FROM per_customer
GROUP BY 1
ORDER BY 1;

-- Q6. How long does it take a returning customer to place the second order?
WITH days AS (
    SELECT DISTINCT customer_unique_id, order_purchase_timestamp::date AS order_day
    FROM v_orders
    WHERE order_status = 'delivered'
), ranked AS (
    SELECT customer_unique_id, order_day,
           ROW_NUMBER() OVER (PARTITION BY customer_unique_id ORDER BY order_day) AS n
    FROM days
), gaps AS (
    SELECT s.order_day - f.order_day AS days_to_second
    FROM ranked f
    JOIN ranked s ON s.customer_unique_id = f.customer_unique_id AND f.n = 1 AND s.n = 2
)
SELECT COUNT(*)                                                         AS returning_customers,
       ROUND(AVG(days_to_second), 1)                                    AS avg_days,
       PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY days_to_second)      AS median_days,
       ROUND(100.0 * COUNT(*) FILTER (WHERE days_to_second <= 90) / COUNT(*), 1) AS pct_within_90_days
FROM gaps;

-- Q7. How much are returning customers worth compared with one-time buyers?
WITH per_customer AS (
    SELECT o.customer_unique_id,
           COUNT(DISTINCT o.order_purchase_timestamp::date) AS order_days,
           SUM(i.price) AS revenue
    FROM v_orders o
    JOIN order_items i USING (order_id)
    WHERE o.order_status = 'delivered'
    GROUP BY o.customer_unique_id
)
SELECT CASE WHEN order_days > 1 THEN 'returning' ELSE 'one-time' END AS customer_type,
       COUNT(*)                                                 AS customers,
       ROUND(AVG(revenue), 2)                                   AS revenue_per_customer,
       ROUND(100 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 1) AS revenue_share_pct
FROM per_customer
GROUP BY 1;

-- Q8. Monthly cohort view: share of each month's buyers who had bought before.
WITH first_purchase AS (
    SELECT c.customer_unique_id,
           MIN(DATE_TRUNC('month', o.order_purchase_timestamp))::date AS first_month
    FROM orders o
    JOIN customers c USING (customer_id)
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT v.purchase_month,
       COUNT(DISTINCT v.customer_unique_id) AS buyers,
       COUNT(DISTINCT v.customer_unique_id) FILTER (WHERE f.first_month < v.purchase_month) AS returning_buyers,
       ROUND(100.0 * COUNT(DISTINCT v.customer_unique_id) FILTER (WHERE f.first_month < v.purchase_month)
             / COUNT(DISTINCT v.customer_unique_id), 2) AS returning_share_pct
FROM v_orders v
JOIN first_purchase f USING (customer_unique_id)
WHERE v.order_status = 'delivered'
GROUP BY v.purchase_month
ORDER BY v.purchase_month;


-- ---------------------------------------------------------------------
-- DELIVERY & LOGISTICS
-- ---------------------------------------------------------------------

-- Q9. How fast are deliveries versus the promise, and how many are late?
SELECT COUNT(*)                                   AS delivered_orders,
       ROUND(AVG(delivery_days)::numeric, 1)      AS avg_delivery_days,
       ROUND(AVG(promised_days)::numeric, 1)      AS avg_promised_days,
       ROUND(AVG(promised_days - delivery_days)::numeric, 1) AS avg_days_early,
       ROUND(100.0 * AVG(is_late::int), 1)        AS late_pct,
       ROUND(AVG(days_late) FILTER (WHERE is_late)::numeric, 1) AS avg_days_late_when_late
FROM v_deliveries;

-- Q10. Where does the time go? (approval -> seller handling -> carrier transit)
SELECT ROUND(AVG(approval_days)::numeric, 2)        AS approval_days,
       ROUND(AVG(seller_handling_days)::numeric, 2) AS seller_handling_days,
       ROUND(AVG(carrier_days)::numeric, 2)         AS carrier_days,
       ROUND(100 * AVG(carrier_days)::numeric / AVG(delivery_days)::numeric, 1) AS carrier_share_pct
FROM v_deliveries;

-- Q11. Which months had the most late deliveries?
SELECT purchase_month,
       COUNT(*)                                AS delivered_orders,
       ROUND(AVG(delivery_days)::numeric, 1)   AS avg_delivery_days,
       ROUND(AVG(promised_days)::numeric, 1)   AS avg_promised_days,
       ROUND(100.0 * AVG(is_late::int), 1)     AS late_pct
FROM v_deliveries
GROUP BY purchase_month
ORDER BY purchase_month;

-- Q12. Which customer states wait longest and get the most late orders?
SELECT customer_state,
       COUNT(*)                               AS delivered_orders,
       ROUND(AVG(delivery_days)::numeric, 1)  AS avg_delivery_days,
       ROUND(100.0 * AVG(is_late::int), 1)    AS late_pct
FROM v_deliveries
GROUP BY customer_state
HAVING COUNT(*) >= 200
ORDER BY late_pct DESC;

-- Q13. Is shipping inside the same state faster?
SELECT (s.seller_state = d.customer_state)    AS same_state,
       COUNT(DISTINCT d.order_id)             AS orders,
       ROUND(AVG(d.delivery_days)::numeric, 1) AS avg_delivery_days,
       ROUND(100.0 * AVG(d.is_late::int), 1)  AS late_pct
FROM v_deliveries d
JOIN order_items i USING (order_id)
JOIN sellers s USING (seller_id)
GROUP BY 1;


-- ---------------------------------------------------------------------
-- PRODUCTS & SELLERS
-- ---------------------------------------------------------------------

-- Q14. How concentrated is revenue among sellers?
WITH seller_rev AS (
    SELECT i.seller_id, SUM(i.price) AS revenue
    FROM v_orders o
    JOIN order_items i USING (order_id)
    WHERE o.is_valid
    GROUP BY i.seller_id
), ranked AS (
    SELECT revenue, NTILE(10) OVER (ORDER BY revenue DESC) AS decile
    FROM seller_rev
)
SELECT (SELECT COUNT(*) FROM seller_rev)                                         AS active_sellers,
       ROUND(100 * SUM(revenue) FILTER (WHERE decile = 1) / SUM(revenue), 1)     AS top10pct_share,
       (SELECT ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY revenue)::numeric, 0) FROM seller_rev) AS median_seller_revenue
FROM ranked;

-- Q15. Revenue share by seller state
SELECT s.seller_state,
       COUNT(DISTINCT s.seller_id)                          AS sellers,
       ROUND(SUM(i.price), 0)                               AS revenue,
       ROUND(100 * SUM(i.price) / SUM(SUM(i.price)) OVER (), 1) AS revenue_share_pct
FROM v_orders o
JOIN order_items i USING (order_id)
JOIN sellers s USING (seller_id)
WHERE o.is_valid
GROUP BY s.seller_state
ORDER BY revenue DESC
LIMIT 10;

-- Q16. Category scorecard: revenue, price, freight burden, rating and late rate
WITH item_cat AS (
    SELECT i.order_id, i.price, i.freight_value,
           COALESCE(t.product_category_name_english, p.product_category_name, '(unknown)') AS category
    FROM v_orders o
    JOIN order_items i USING (order_id)
    JOIN products p USING (product_id)
    LEFT JOIN product_category_translation t USING (product_category_name)
    WHERE o.is_valid
), order_cat AS (
    SELECT DISTINCT order_id, category FROM item_cat
)
SELECT c.category,
       ROUND(SUM(c.price), 0)                               AS revenue,
       COUNT(DISTINCT c.order_id)                           AS orders,
       ROUND(AVG(c.price), 2)                               AS avg_item_price,
       ROUND(100 * SUM(c.freight_value) / SUM(c.price), 1)  AS freight_pct,
       (SELECT ROUND(AVG(r.review_score), 2)
          FROM order_cat oc JOIN order_reviews r USING (order_id)
         WHERE oc.category = c.category)                    AS avg_review,
       (SELECT ROUND(100.0 * AVG(d.is_late::int), 1)
          FROM order_cat oc JOIN v_deliveries d USING (order_id)
         WHERE oc.category = c.category)                    AS late_pct
FROM item_cat c
GROUP BY c.category
ORDER BY revenue DESC
LIMIT 15;


-- ---------------------------------------------------------------------
-- REVIEWS & PAYMENTS
-- ---------------------------------------------------------------------

-- Q17. How does lateness change the review score?
SELECT CASE WHEN d.days_late <= 0  THEN '0 - on time'
            WHEN d.days_late <= 3  THEN '1 - 1-3 days late'
            WHEN d.days_late <= 7  THEN '2 - 4-7 days late'
            WHEN d.days_late <= 14 THEN '3 - 8-14 days late'
            ELSE                        '4 - 15+ days late' END AS delivery_outcome,
       COUNT(*)                          AS reviews,
       ROUND(AVG(r.review_score), 2)     AS avg_review
FROM v_deliveries d
JOIN order_reviews r USING (order_id)
GROUP BY 1
ORDER BY 1;

-- Q18. What share of each star rating comes from late orders?
SELECT r.review_score,
       COUNT(DISTINCT d.order_id)                                                   AS orders,
       ROUND(100.0 * COUNT(DISTINCT d.order_id) FILTER (WHERE d.is_late)
             / COUNT(DISTINCT d.order_id), 1)                                       AS late_pct
FROM v_deliveries d
JOIN order_reviews r USING (order_id)
GROUP BY r.review_score
ORDER BY r.review_score;

-- Q19. Monthly late rate vs average review score
SELECT o.purchase_month,
       ROUND(AVG(r.review_score), 2)                                 AS avg_review,
       (SELECT ROUND(100.0 * AVG(d.is_late::int), 1)
          FROM v_deliveries d WHERE d.purchase_month = o.purchase_month) AS late_pct
FROM v_orders o
JOIN order_reviews r USING (order_id)
GROUP BY o.purchase_month
ORDER BY o.purchase_month;

-- Q20. How do customers pay, and do installments go with bigger baskets?
SELECT p.payment_type,
       ROUND(SUM(p.payment_value), 0)                                    AS payment_value,
       ROUND(100 * SUM(p.payment_value) / SUM(SUM(p.payment_value)) OVER (), 1) AS share_pct,
       ROUND(AVG(p.payment_installments), 1)                             AS avg_installments
FROM v_orders o
JOIN order_payments p USING (order_id)
WHERE o.is_valid
GROUP BY p.payment_type
ORDER BY payment_value DESC;

SELECT p.payment_installments,
       COUNT(DISTINCT p.order_id)                                  AS orders,
       ROUND(SUM(p.payment_value) / COUNT(DISTINCT p.order_id), 2) AS avg_payment_per_order
FROM v_orders o
JOIN order_payments p USING (order_id)
WHERE o.is_valid
  AND p.payment_installments BETWEEN 1 AND 10
GROUP BY p.payment_installments
ORDER BY p.payment_installments;
