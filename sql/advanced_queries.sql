-- Advanced SQL: window functions, RFM segmentation, cohort retention, seller performance.
-- Run from the project root:  python -m olist.run_sql sql/advanced_queries.sql

-- A1. Running total of revenue + month-over-month growth (2017-01 to 2018-08: complete months)
WITH monthly AS (
    SELECT date_trunc('month', CAST(o.order_purchase_timestamp AS TIMESTAMP)) AS month,
           SUM(i.price) AS revenue
    FROM 'data/olist_orders_dataset.csv' o
    JOIN 'data/olist_order_items_dataset.csv' i USING (order_id)
    WHERE o.order_status = 'delivered'
      AND CAST(o.order_purchase_timestamp AS DATE) BETWEEN DATE '2017-01-01' AND DATE '2018-08-31'
    GROUP BY 1
)
SELECT month,
       ROUND(revenue, 0)                            AS revenue,
       ROUND(SUM(revenue) OVER (ORDER BY month), 0) AS running_total,
       ROUND(100 * (revenue / LAG(revenue) OVER (ORDER BY month) - 1), 1) AS growth_pct
FROM monthly
ORDER BY month;

-- A2. Top 3 sellers by revenue in each customer state
WITH s AS (
    SELECT c.customer_state AS state, i.seller_id, SUM(i.price) AS revenue
    FROM 'data/olist_orders_dataset.csv' o
    JOIN 'data/olist_order_items_dataset.csv' i USING (order_id)
    JOIN 'data/olist_customers_dataset.csv' c USING (customer_id)
    WHERE o.order_status = 'delivered'
    GROUP BY 1, 2
),
ranked AS (
    SELECT *, RANK() OVER (PARTITION BY state ORDER BY revenue DESC) AS rnk FROM s
)
SELECT state, rnk, seller_id, ROUND(revenue, 0) AS revenue
FROM ranked
WHERE rnk <= 3
ORDER BY state, rnk;

-- A3. RFM segmentation (Recency, Frequency, Monetary)
-- Limit: 97% of customers have a single order, so NTILE on frequency would split identical
-- customers at random. Frequency is therefore scored with a simple rule instead.
WITH orders AS (
    SELECT c.customer_unique_id AS customer,
           o.order_id,
           CAST(o.order_purchase_timestamp AS TIMESTAMP) AS ts,
           SUM(i.price) AS amount
    FROM 'data/olist_orders_dataset.csv' o
    JOIN 'data/olist_customers_dataset.csv' c USING (customer_id)
    JOIN 'data/olist_order_items_dataset.csv' i USING (order_id)
    WHERE o.order_status = 'delivered'
    GROUP BY 1, 2, 3
),
rfm AS (
    SELECT customer,
           date_diff('day', MAX(ts), (SELECT MAX(ts) FROM orders)) AS recency_days,
           COUNT(*)    AS frequency,
           SUM(amount) AS monetary
    FROM orders
    GROUP BY 1
),
scored AS (
    SELECT *,
           NTILE(4) OVER (ORDER BY recency_days DESC, customer) AS r_score,  -- 4 = most recent
           NTILE(4) OVER (ORDER BY monetary, customer)          AS m_score   -- 4 = highest spend
    FROM rfm
)
SELECT CASE WHEN frequency >= 2                  THEN '1. repeat customers'
            WHEN r_score >= 3 AND m_score = 4    THEN '2. recent big spenders'
            WHEN r_score >= 3                    THEN '3. recent, one order'
            WHEN m_score = 4                     THEN '4. big spenders to win back'
            ELSE                                      '5. inactive, one order' END AS segment,
       COUNT(*)                                             AS customers,
       ROUND(AVG(recency_days), 0)                          AS avg_recency_days,
       ROUND(AVG(monetary), 0)                              AS avg_spent,
       ROUND(100 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 1) AS pct_revenue
FROM scored
GROUP BY 1
ORDER BY 1;

-- A4. Monthly cohort retention: % of each cohort ordering again 1, 2, 3... months later
WITH o AS (
    SELECT c.customer_unique_id AS customer,
           date_trunc('month', CAST(o.order_purchase_timestamp AS TIMESTAMP)) AS month
    FROM 'data/olist_orders_dataset.csv' o
    JOIN 'data/olist_customers_dataset.csv' c USING (customer_id)
    WHERE o.order_status = 'delivered'
),
first_order AS (SELECT customer, MIN(month) AS cohort FROM o GROUP BY 1),
counts AS (
    SELECT f.cohort,
           date_diff('month', f.cohort, o.month) AS months_after,
           COUNT(DISTINCT o.customer)            AS customers
    FROM o JOIN first_order f USING (customer)
    WHERE f.cohort >= DATE '2017-01-01'
    GROUP BY 1, 2
)
SELECT *,
       ROUND(100.0 * customers / FIRST_VALUE(customers) OVER (PARTITION BY cohort ORDER BY months_after), 2)
           AS pct_of_cohort
FROM counts
ORDER BY cohort, months_after;

-- A5. Delivery performance per seller (at least 30 delivered orders)
WITH seller_orders AS (   -- one row per seller and order, whatever the number of items
    SELECT DISTINCT i.seller_id, o.order_id,
           CAST(o.order_estimated_delivery_date AS DATE) AS estimated,
           CAST(o.order_delivered_customer_date AS DATE) AS delivered
    FROM 'data/olist_orders_dataset.csv' o
    JOIN 'data/olist_order_items_dataset.csv' i USING (order_id)
    WHERE o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
)
SELECT seller_id,
       COUNT(*)                                                        AS orders,
       ROUND(AVG(date_diff('day', estimated, delivered)), 1)           AS avg_delay_days,
       ROUND(100 * AVG(CASE WHEN delivered > estimated THEN 1 ELSE 0 END), 1) AS pct_late
FROM seller_orders
GROUP BY 1
HAVING COUNT(*) >= 30
ORDER BY pct_late DESC, orders DESC;
