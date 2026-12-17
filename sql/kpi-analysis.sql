-- ============================================================
-- SQL-FIRST BUSINESS DATABASE & KPI REPORTING SYSTEM
-- Schema: regions -> employees/customers -> orders -> order_items -> products
-- Techniques: multi-table joins, RANK/DENSE_RANK, ROW_NUMBER (top-N per group),
--             running totals, LAG (MoM growth), moving averages
-- ============================================================

-- ------------------------------------------------------------
-- 1. BASE REVENUE VIEW — joins 5 tables: order_items, orders,
--    products, customers, employees. Excludes cancelled orders.
-- ------------------------------------------------------------
DROP VIEW IF EXISTS vw_order_line_revenue;
CREATE VIEW vw_order_line_revenue AS
SELECT
    oi.order_item_id,
    o.order_id,
    o.order_date,
    strftime('%Y-%m', o.order_date) AS order_month,
    o.status,
    c.customer_id,
    c.segment AS customer_segment,
    r.region_name,
    e.employee_id,
    e.employee_name,
    e.role AS employee_role,
    p.product_id,
    p.product_name,
    p.category,
    oi.quantity,
    oi.discount_pct,
    p.unit_price,
    p.unit_cost,
    ROUND(oi.quantity * p.unit_price * (1 - oi.discount_pct), 2) AS line_revenue,
    ROUND(oi.quantity * p.unit_cost, 2) AS line_cost,
    ROUND(oi.quantity * p.unit_price * (1 - oi.discount_pct) - oi.quantity * p.unit_cost, 2) AS line_margin
FROM order_items oi
JOIN orders o     ON oi.order_id = o.order_id
JOIN products p   ON oi.product_id = p.product_id
JOIN customers c  ON o.customer_id = c.customer_id
JOIN regions r    ON c.region_id = r.region_id
JOIN employees e  ON o.employee_id = e.employee_id
WHERE o.status = 'Completed';

-- ------------------------------------------------------------
-- 2. MONTHLY SALES SUMMARY + RUNNING TOTAL + MoM GROWTH + 
--    3-MONTH MOVING AVERAGE (window functions on aggregated data)
-- ------------------------------------------------------------
DROP VIEW IF EXISTS vw_monthly_sales;
CREATE VIEW vw_monthly_sales AS
WITH monthly AS (
    SELECT order_month, ROUND(SUM(line_revenue),2) AS revenue, ROUND(SUM(line_margin),2) AS margin,
           COUNT(DISTINCT order_id) AS orders
    FROM vw_order_line_revenue
    GROUP BY order_month
)
SELECT
    order_month,
    revenue,
    margin,
    orders,
    ROUND(SUM(revenue) OVER (ORDER BY order_month ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW), 2) AS running_total_revenue,
    ROUND(AVG(revenue) OVER (ORDER BY order_month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2) AS revenue_3mo_moving_avg,
    LAG(revenue) OVER (ORDER BY order_month) AS prev_month_revenue,
    ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY order_month)) / NULLIF(LAG(revenue) OVER (ORDER BY order_month), 0), 1) AS mom_growth_pct
FROM monthly
ORDER BY order_month;

-- ------------------------------------------------------------
-- 3. SALES REP PERFORMANCE — RANK/DENSE_RANK across all reps,
--    plus rank WITHIN each region (PARTITION BY)
-- ------------------------------------------------------------
DROP VIEW IF EXISTS vw_rep_performance;
CREATE VIEW vw_rep_performance AS
WITH rep_totals AS (
    SELECT employee_id, employee_name, employee_role, region_name,
           ROUND(SUM(line_revenue),2) AS total_revenue,
           ROUND(SUM(line_margin),2) AS total_margin,
           COUNT(DISTINCT order_id) AS num_orders
    FROM vw_order_line_revenue
    GROUP BY employee_id, employee_name, employee_role, region_name
)
SELECT
    *,
    RANK() OVER (ORDER BY total_revenue DESC) AS company_rank,
    RANK() OVER (PARTITION BY region_name ORDER BY total_revenue DESC) AS rank_within_region,
    ROUND(total_revenue / num_orders, 2) AS avg_order_value
FROM rep_totals
ORDER BY total_revenue DESC;

-- ------------------------------------------------------------
-- 4. TOP-3 PRODUCTS PER CATEGORY — classic ROW_NUMBER() PARTITION BY
--    (one of the most common real-world + interview SQL patterns)
-- ------------------------------------------------------------
DROP VIEW IF EXISTS vw_top_products_per_category;
CREATE VIEW vw_top_products_per_category AS
WITH product_totals AS (
    SELECT category, product_id, product_name,
           ROUND(SUM(line_revenue),2) AS total_revenue,
           SUM(quantity) AS units_sold
    FROM vw_order_line_revenue
    GROUP BY category, product_id, product_name
),
ranked AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY category ORDER BY total_revenue DESC) AS rank_in_category
    FROM product_totals
)
SELECT category, product_name, total_revenue, units_sold, rank_in_category
FROM ranked
WHERE rank_in_category <= 3
ORDER BY category, rank_in_category;

-- ------------------------------------------------------------
-- 5. REGIONAL PERFORMANCE SUMMARY
-- ------------------------------------------------------------
DROP VIEW IF EXISTS vw_region_performance;
CREATE VIEW vw_region_performance AS
SELECT
    region_name,
    ROUND(SUM(line_revenue),2) AS total_revenue,
    ROUND(SUM(line_margin),2) AS total_margin,
    ROUND(100.0 * SUM(line_margin) / NULLIF(SUM(line_revenue),0), 1) AS margin_pct,
    COUNT(DISTINCT order_id) AS num_orders,
    COUNT(DISTINCT customer_id) AS num_customers
FROM vw_order_line_revenue
GROUP BY region_name
ORDER BY total_revenue DESC;

-- ------------------------------------------------------------
-- 6. ORDER QUALITY: return/cancellation rate by category
--    (uses full orders table, not just completed, to compute rates)
-- ------------------------------------------------------------
DROP VIEW IF EXISTS vw_category_quality;
CREATE VIEW vw_category_quality AS
WITH all_items AS (
    SELECT o.status, p.category
    FROM order_items oi
    JOIN orders o ON oi.order_id = o.order_id
    JOIN products p ON oi.product_id = p.product_id
)
SELECT
    category,
    COUNT(*) AS total_line_items,
    SUM(CASE WHEN status='Returned' THEN 1 ELSE 0 END) AS returned_items,
    ROUND(100.0 * SUM(CASE WHEN status='Returned' THEN 1 ELSE 0 END) / COUNT(*), 1) AS return_rate_pct
FROM all_items
GROUP BY category
ORDER BY return_rate_pct DESC;

-- ------------------------------------------------------------
-- 7. HEADLINE QUERY: top-line KPI summary
-- ------------------------------------------------------------
SELECT
    (SELECT ROUND(SUM(line_revenue),2) FROM vw_order_line_revenue) AS total_revenue,
    (SELECT ROUND(SUM(line_margin),2) FROM vw_order_line_revenue) AS total_margin,
    (SELECT COUNT(DISTINCT order_id) FROM vw_order_line_revenue) AS total_orders,
    (SELECT COUNT(DISTINCT customer_id) FROM vw_order_line_revenue) AS active_customers;
