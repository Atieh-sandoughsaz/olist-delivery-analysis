-- Olist delivery analysis: late rate by product category

-- ============================================================
-- Late rate per category, worst first, categories with at least 100 orders.
-- Step 1 (order_category): one row per order and category, with a 1/0 late flag.
--   DISTINCT stops an order with several items in the same category counting twice.
--   LEFT JOIN to the translation table keeps products with no English name (NULL category).
-- Step 2: same late-rate formula as before, grouped by category.
-- An order with items in two categories appears in both, so order counts
-- add up to more than 96,470.
-- Worst: audio 11.78%, home_confort 9.44%, fashion_underwear_beach 9.40%
-- ============================================================
WITH order_category AS (
    SELECT DISTINCT
           o.order_id,
           t.product_category_name_english AS category,
           CASE WHEN o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date
                THEN 1 ELSE 0 END AS is_late
    FROM orders AS o
    INNER JOIN order_items AS oi
        ON o.order_id = oi.order_id
    INNER JOIN products AS p
        ON oi.product_id = p.product_id
    LEFT JOIN product_category_translation AS t
        ON p.product_category_name = t.product_category_name
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
)
SELECT category,
       COUNT(*) AS orders,
       SUM(is_late) AS late_orders,
       ROUND(100.0 * SUM(is_late) / COUNT(*), 2) AS late_rate_pct
FROM order_category
GROUP BY category
HAVING COUNT(*) >= 100
ORDER BY late_rate_pct DESC;
