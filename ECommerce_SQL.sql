USE ecommerce_portfolio;
SELECT order_date,SUM(revenue) AS revenue FROM completed_sales GROUP BY order_date ORDER BY order_date;
-- 16 Top products by units
SELECT p.id,p.name,SUM(s.quantity) AS units FROM completed_sales s JOIN products p ON p.id=s.product_id GROUP BY p.id,p.name ORDER BY units DESC LIMIT 10;
-- 17 Top products by revenue
SELECT p.id,p.name,SUM(s.revenue) AS revenue FROM completed_sales s JOIN products p ON p.id=s.product_id GROUP BY p.id,p.name ORDER BY revenue DESC LIMIT 10;
-- 18 Product profit
SELECT p.id,p.name,SUM(s.gross_profit) AS profit FROM completed_sales s JOIN products p ON p.id=s.product_id GROUP BY p.id,p.name ORDER BY profit DESC;
-- 19 Category revenue
SELECT c.name,SUM(s.revenue) AS revenue FROM completed_sales s JOIN products p ON p.id=s.product_id JOIN categories c ON c.id=p.category_id GROUP BY c.id,c.name ORDER BY revenue DESC;
-- 20 Category profit
SELECT c.name,SUM(s.gross_profit) AS profit FROM completed_sales s JOIN products p ON p.id=s.product_id JOIN categories c ON c.id=p.category_id GROUP BY c.id,c.name ORDER BY profit DESC;
-- 21 Supplier revenue
SELECT u.name,SUM(s.revenue) AS revenue FROM completed_sales s JOIN products p ON p.id=s.product_id JOIN suppliers u ON u.id=p.supplier_id GROUP BY u.id,u.name;
-- 22 Regional revenue
SELECT c.city,SUM(s.revenue) AS revenue FROM completed_sales s JOIN customers c ON c.id=s.customer_id GROUP BY c.city ORDER BY revenue DESC;
-- 23 Regional customer counts
SELECT city,COUNT(*) AS customers FROM customers GROUP BY city;
-- 24 Regional order counts
SELECT c.city,COUNT(*) AS orders FROM orders o JOIN customers c ON c.id=o.customer_id GROUP BY c.city;
-- 25 Historical customer value
SELECT c.id,c.name,COALESCE(SUM(s.revenue),0) AS historical_value FROM customers c LEFT JOIN completed_sales s ON s.customer_id=c.id GROUP BY c.id,c.name ORDER BY historical_value DESC;
-- 26 Repeat buyers
SELECT customer_id,COUNT(DISTINCT order_id) AS purchases FROM completed_sales GROUP BY customer_id HAVING purchases>1;
-- 27 Repeat buyer rate among completed buyers
WITH buyers AS (SELECT customer_id,COUNT(DISTINCT order_id) AS n FROM completed_sales GROUP BY customer_id) SELECT ROUND(100*AVG(n>1),2) AS repeat_buyer_pct FROM buyers;
-- 28 Customers without completed purchases
SELECT c.id,c.name FROM customers c WHERE NOT EXISTS (SELECT 1 FROM completed_sales s WHERE s.customer_id=c.id);
-- 29 Customer signup trend
SELECT DATE_FORMAT(joined,'%Y-%m') AS month,COUNT(*) AS signups FROM customers GROUP BY month ORDER BY month;
-- 30 First purchase
SELECT customer_id,MIN(order_date) AS first_purchase FROM completed_sales GROUP BY customer_id;
-- 31 Low stock
SELECT p.name,i.stock FROM inventory i JOIN products p ON p.id=i.product_id WHERE i.stock<20 ORDER BY i.stock;
-- 32 Out of stock
SELECT p.name FROM inventory i JOIN products p ON p.id=i.product_id WHERE i.stock=0;
-- 33 Inventory cost value
SELECT SUM(i.stock*p.cost) AS inventory_cost FROM inventory i JOIN products p ON p.id=i.product_id;
-- 34 Stock by category
SELECT c.name,SUM(i.stock) AS units FROM inventory i JOIN products p ON p.id=i.product_id JOIN categories c ON c.id=p.category_id GROUP BY c.id,c.name;
-- 35 Above average price
SELECT name,price FROM products WHERE price>(SELECT AVG(price) FROM products);
-- 36 Products without completed sales
SELECT p.id,p.name FROM products p WHERE NOT EXISTS (SELECT 1 FROM completed_sales s WHERE s.product_id=p.id);
-- 37 Payment methods
SELECT method,COUNT(*) AS payments,SUM(amount) AS amount FROM payments WHERE status='paid' GROUP BY method;
-- 38 Payment status
SELECT status,COUNT(*) AS payments,SUM(amount) AS amount FROM payments GROUP BY status;
-- 39 Refunded amounts
SELECT SUM(amount) AS refunded_amount FROM payments WHERE status='refunded';
-- 40 Average delivery duration
SELECT AVG(DATEDIFF(delivered,shipped)) AS days FROM shipments WHERE delivered IS NOT NULL;
-- 41 Order to delivery duration
SELECT AVG(DATEDIFF(s.delivered,o.order_date)) AS days FROM shipments s JOIN orders o ON o.id=s.order_id WHERE s.delivered IS NOT NULL;
-- 42 Product ratings
SELECT p.id,p.name,AVG(r.rating) AS rating,COUNT(r.rating) AS reviews FROM products p LEFT JOIN reviews r ON r.product_id=p.id GROUP BY p.id,p.name ORDER BY rating DESC;
-- 43 Rating distribution
SELECT rating,COUNT(*) AS reviews FROM reviews GROUP BY rating ORDER BY rating;
-- 44 Monthly growth
WITH m AS (SELECT DATE_FORMAT(order_date,'%Y-%m') AS month,SUM(revenue) AS revenue FROM completed_sales GROUP BY month), l AS (SELECT m.*,LAG(revenue) OVER(ORDER BY month) AS prior FROM m) SELECT *,ROUND(100*(revenue-prior)/NULLIF(prior,0),2) AS growth_pct FROM l ORDER BY month;
-- 45 Running revenue
WITH m AS (SELECT DATE_FORMAT(order_date,'%Y-%m') AS month,SUM(revenue) AS revenue FROM completed_sales GROUP BY month) SELECT *,SUM(revenue) OVER(ORDER BY month ROWS UNBOUNDED PRECEDING) AS running_revenue FROM m;
-- 46 Three month moving average
WITH m AS (SELECT DATE_FORMAT(order_date,'%Y-%m') AS month,SUM(revenue) AS revenue FROM completed_sales GROUP BY month) SELECT *,AVG(revenue) OVER(ORDER BY month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS moving_avg FROM m;
-- 47 Baseline next-month estimate (last three observed months)
WITH m AS (SELECT DATE_FORMAT(order_date,'%Y-%m') AS month,SUM(revenue) AS revenue FROM completed_sales GROUP BY month ORDER BY month DESC LIMIT 3) SELECT AVG(revenue) AS next_month_baseline FROM m;
-- 48 Product revenue rank within category
WITH p AS (SELECT x.id,x.name,x.category_id,SUM(s.revenue) AS revenue FROM products x JOIN completed_sales s ON s.product_id=x.id GROUP BY x.id,x.name,x.category_id) SELECT *,DENSE_RANK() OVER(PARTITION BY category_id ORDER BY revenue DESC) AS category_rank FROM p;
-- 49 Customer RFM scores (reference date follows dataset)
WITH r AS (SELECT customer_id,DATEDIFF((SELECT DATE_ADD(MAX(order_date),INTERVAL 1 DAY) FROM completed_sales),MAX(order_date)) AS recency,COUNT(DISTINCT order_id) AS frequency,SUM(revenue) AS monetary FROM completed_sales GROUP BY customer_id), scores AS (SELECT *,NTILE(5) OVER(ORDER BY recency DESC,customer_id) AS r_score,NTILE(5) OVER(ORDER BY frequency,customer_id) AS f_score,NTILE(5) OVER(ORDER BY monetary,customer_id) AS m_score FROM r) SELECT *,CASE WHEN r_score>=4 AND f_score>=4 AND m_score>=4 THEN 'Champions' WHEN r_score<=2 AND f_score>=4 THEN 'At risk' WHEN r_score>=4 THEN 'Recent buyers' ELSE 'Other' END AS segment FROM scores;
-- 50 Revenue contribution
WITH p AS (SELECT product_id,SUM(revenue) AS revenue FROM completed_sales GROUP BY product_id) SELECT *,ROUND(100*revenue/NULLIF(SUM(revenue) OVER(),0),2) AS contribution_pct FROM p ORDER BY revenue DESC;
-- 51 Return rate
SELECT ROUND(100*AVG(status='returned'),2) AS return_pct FROM orders;
-- 52 Cancellation rate
SELECT ROUND(100*AVG(status='cancelled'),2) AS cancellation_pct FROM orders;
-- 53 Payment reconciliation (expect zero rows)
SELECT p.order_id,p.amount,SUM(d.quantity*d.unit_price) AS calculated FROM payments p JOIN order_details d ON d.order_id=p.order_id GROUP BY p.order_id,p.amount HAVING p.amount<>calculated;
-- 54 Existing function test
SELECT order_total(1) AS sample_order_total;
-- 55 Index inspection
SHOW INDEX FROM orders;
-- 56 Execution plan
EXPLAIN SELECT * FROM orders WHERE order_date BETWEEN '2025-01-01' AND '2025-01-31';
-- 57 Routine verification
SHOW PROCEDURE STATUS WHERE Db='ecommerce_portfolio';
-- 58 Trigger verification
SHOW TRIGGERS FROM ecommerce_portfolio;
-- 59 Current account permissions (read-only)
SHOW GRANTS;
-- Optional administrator-only security example (not executed):
-- CREATE ROLE IF NOT EXISTS 'ecommerce_analyst';
-- GRANT SELECT ON ecommerce_portfolio.completed_sales TO 'ecommerce_analyst';
-- GRANT SELECT ON ecommerce_portfolio.products TO 'ecommerce_analyst';
-- Assign the role only to an appropriate existing account.
SELECT 'Final analytics script reached end' AS completion_status;
