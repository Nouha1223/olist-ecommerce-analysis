-- Business questions answered in SQL (DuckDB, directly on the CSV files).
-- Run from the project root:  python -m olist.run_sql sql/queries.sql
--
-- "Late" means delivered on a calendar day AFTER the estimated day. The estimate is stored
-- as midnight, so comparing raw timestamps would flag same-day deliveries as late.

-- 1. Number of delivered orders and revenue per month
SELECT
    date_trunc('month', CAST(o.order_purchase_timestamp AS TIMESTAMP)) AS month,
    COUNT(DISTINCT o.order_id)                                         AS orders,
    ROUND(SUM(i.price), 2)                                             AS revenue
FROM 'data/olist_orders_dataset.csv' o
JOIN 'data/olist_order_items_dataset.csv' i USING (order_id)
WHERE o.order_status = 'delivered'
GROUP BY 1
ORDER BY 1;

-- 2. Top 10 product categories by revenue (in English)
SELECT t.product_category_name_english AS category,
       ROUND(SUM(i.price), 2)          AS revenue
FROM 'data/olist_orders_dataset.csv' o
JOIN 'data/olist_order_items_dataset.csv' i USING (order_id)
JOIN 'data/olist_products_dataset.csv' p USING (product_id)
JOIN 'data/product_category_name_translation.csv' t USING (product_category_name)
WHERE o.order_status = 'delivered'
GROUP BY 1
ORDER BY revenue DESC
LIMIT 10;

-- 3. Delivery time and share of late orders per customer state
SELECT c.customer_state,
       COUNT(*) AS orders,
       ROUND(AVG(date_diff('second', CAST(o.order_purchase_timestamp AS TIMESTAMP),
                           CAST(o.order_delivered_customer_date AS TIMESTAMP)) / 86400.0), 1) AS avg_delivery_days,
       ROUND(100 * AVG(CASE WHEN CAST(o.order_delivered_customer_date AS DATE)
                               > CAST(o.order_estimated_delivery_date AS DATE)
                            THEN 1 ELSE 0 END), 1) AS pct_late
FROM 'data/olist_orders_dataset.csv' o
JOIN 'data/olist_customers_dataset.csv' c USING (customer_id)
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY 1
ORDER BY avg_delivery_days DESC;

-- 4. Average review score: late vs on-time deliveries (most recent review of each order)
WITH r AS (
    SELECT order_id, arg_max(review_score, review_answer_timestamp) AS score
    FROM 'data/olist_order_reviews_dataset.csv'
    GROUP BY order_id
)
SELECT CASE WHEN CAST(o.order_delivered_customer_date AS DATE)
                 > CAST(o.order_estimated_delivery_date AS DATE)
            THEN 'late' ELSE 'on time' END AS delivery,
       COUNT(*)               AS reviewed_orders,
       ROUND(AVG(r.score), 2) AS avg_score,
       ROUND(100 * AVG(CASE WHEN r.score = 1 THEN 1 ELSE 0 END), 1) AS pct_one_star
FROM 'data/olist_orders_dataset.csv' o
JOIN r USING (order_id)
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY 1
ORDER BY 1;

-- 5. Share of customers with more than one delivered order
WITH n AS (
    SELECT c.customer_unique_id, COUNT(DISTINCT o.order_id) AS nb_orders
    FROM 'data/olist_orders_dataset.csv' o
    JOIN 'data/olist_customers_dataset.csv' c USING (customer_id)
    WHERE o.order_status = 'delivered'
    GROUP BY 1
)
SELECT COUNT(*) AS customers,
       ROUND(100 * AVG(CASE WHEN nb_orders >= 2 THEN 1 ELSE 0 END), 2) AS pct_returning
FROM n;
