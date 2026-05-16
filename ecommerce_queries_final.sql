-- ============================================================
-- E-COMMERCE ANALYTICS PROJECT
-- PostgreSQL Queries | 15 Business Analytics Questions
-- ============================================================

SET search_path = public;


-- ════════════════════════════════════════════════════════════
-- SECTION A | BEGINNER (Q1 - Q5)
-- ════════════════════════════════════════════════════════════

-- Q1. Find the top 5 cities by total number of customers.

SELECT
	"city",
	COUNT("customer_id") AS "Total_no_of_customers"
FROM "customers"
GROUP BY "city"
ORDER BY "Total_no_of_customers" DESC
LIMIT 5;

-- ─────────────────────────────────────────────────────────────

-- Q2. What is the count of orders by order status?
--     Order by count descending.

SELECT
	"order_status",
	COUNT("order_id") AS "Total_count"
FROM "orders"
GROUP BY "order_status"
ORDER BY "Total_count" DESC;

-- ─────────────────────────────────────────────────────────────

-- Q3. Find all products that are out of stock.

SELECT
	"product_id",
	"product_name",
	"stock_quantity"
FROM "products"
WHERE "stock_quantity" = 0;

-- ─────────────────────────────────────────────────────────────

-- Q4. What is the count of payments by payment method?

SELECT
	"payment_method",
	COUNT("payment_id") AS "Total_count"
FROM "payments"
GROUP BY "payment_method"
ORDER BY "Total_count" DESC;

-- ─────────────────────────────────────────────────────────────

-- Q5. Find the top 10 most expensive products.
--     Show product name, category, and price.

SELECT
	pd."product_id",
	pd."product_name",
	ct."category_name",
	pd."price"
FROM "products" pd
INNER JOIN "categories" ct ON pd."category_id" = ct."category_id"
ORDER BY pd."price" DESC
LIMIT 10;


-- ════════════════════════════════════════════════════════════
-- SECTION B | INTERMEDIATE (Q6 - Q10)
-- ════════════════════════════════════════════════════════════

-- Q6. Find the top 5 customers by total amount spent
--     across all orders.

WITH "cte" AS (
	SELECT
		oi."order_id",
		ct."customer_id",
		ct."customer_name",
		(oi."quantity" * oi."item_price") AS "Total_spent"
	FROM "order_items" oi
	INNER JOIN "orders" od ON od."order_id" = oi."order_id"
	INNER JOIN "customers" ct ON ct."customer_id" = od."customer_id"
),
"cte2" AS (
	SELECT
		"customer_id",
		"customer_name",
		SUM("Total_spent") AS "Grand_total"
	FROM "cte"
	GROUP BY "customer_id","customer_name"
)
SELECT
	"customer_id",
	"customer_name",
	"Grand_total"
FROM "cte2"
ORDER BY "Grand_total" DESC
LIMIT 5;

-- ─────────────────────────────────────────────────────────────

-- Q7. Which product category generates the highest total revenue?

WITH "cte" AS (
	SELECT
		oi."product_id",
		pd."category_id",
		(oi."quantity" * oi."item_price") AS "Total"
	FROM "order_items" oi
	INNER JOIN "products" pd ON pd."product_id" = oi."product_id"
)
SELECT
	ct."category_id",
	ct."category_name",
	SUM(co."Total") AS "Total_revenue"
FROM "cte" co
INNER JOIN "categories" ct ON ct."category_id" = co."category_id"
GROUP BY ct."category_id",ct."category_name"
ORDER BY "Total_revenue" DESC;

-- ─────────────────────────────────────────────────────────────

-- Q8. Find all orders where payment status is pending
--     but order status is delivered.

SELECT
	pa."payment_id",
	pa."payment_method",
	pa."payment_status",
	od."order_id",
	od."order_status"
FROM "payments" pa
LEFT JOIN "orders" od USING("order_id")
WHERE od."order_status" = 'Delivered'
AND pa."payment_status" = 'Pending';

-- ─────────────────────────────────────────────────────────────

-- Q9. Calculate the average number of days between order date
--     and delivery date for each city.
--     Only consider delivered shipments.

WITH "cte" AS (
	SELECT
		od."order_id",
		od."order_date",
		od."customer_id",
		sh."delivery_date",
		(sh."delivery_date" - od."order_date") AS "Days"
	FROM "orders" od
	INNER JOIN "shipments" sh USING("order_id")
	WHERE sh."shipment_status" = 'Delivered'
)
SELECT
	ct."city",
	ROUND(AVG(cto."Days"),2) AS "Average_days"
FROM "cte" cto
INNER JOIN "customers" ct USING("customer_id")
GROUP BY ct."city"
ORDER BY "Average_days" DESC;

-- ─────────────────────────────────────────────────────────────

-- Q10. Find the month wise revenue trend for all years.
--      Show year, month, total revenue and total orders.

SELECT
	EXTRACT(YEAR FROM od."order_date") AS "Year",
	EXTRACT(MONTH FROM od."order_date") AS "Month_no",
	TO_CHAR(od."order_date",'Month') AS "Month_name",
	COUNT(DISTINCT od."order_id") AS "Total_orders",
	SUM(oi."quantity" * oi."item_price") AS "Total_revenue"
FROM "orders" od
INNER JOIN "order_items" oi ON oi."order_id" = od."order_id"
GROUP BY "Year","Month_no","Month_name"
ORDER BY "Year","Month_no";


-- ════════════════════════════════════════════════════════════
-- SECTION C | ADVANCED (Q11 - Q15)
-- ════════════════════════════════════════════════════════════

-- Q11. Find the top 3 best selling products per category
--      by total quantity sold. Use window functions.

WITH "cte" AS (
	SELECT
		pd."product_id",
		pd."product_name",
		pd."category_id",
		ct."category_name",
		SUM(oi."quantity") AS "Total_quantity"
	FROM "products" pd
	INNER JOIN "order_items" oi ON oi."product_id" = pd."product_id"
	INNER JOIN "categories" ct ON ct."category_id" = pd."category_id"
	GROUP BY pd."product_id",pd."product_name",pd."category_id",ct."category_name"
),
"cte2" AS (
	SELECT
		"product_id",
		"product_name",
		"category_id",
		"category_name",
		"Total_quantity",
		DENSE_RANK() OVER(
			PARTITION BY "category_name"
			ORDER BY "Total_quantity" DESC
		) AS "Rank"
	FROM "cte"
)
SELECT * FROM "cte2"
WHERE "Rank" <= 3
ORDER BY "category_id" ASC,"Rank" ASC;

-- ─────────────────────────────────────────────────────────────

-- Q12. Calculate the month over month revenue growth percentage.
--      Use LAG().

WITH "cte" AS (
	SELECT
		EXTRACT(YEAR FROM od."order_date") AS "Year",
		EXTRACT(MONTH FROM od."order_date") AS "Month",
		SUM(oi."quantity" * oi."item_price") AS "Total_revenue"
	FROM "orders" od
	INNER JOIN "order_items" oi ON oi."order_id" = od."order_id"
	GROUP BY "Year","Month"
),
"cte2" AS (
	SELECT
		"Year",
		"Month",
		"Total_revenue",
		LAG("Total_revenue") OVER(
			ORDER BY "Year","Month"
		) AS "Prev_revenue",
		"Total_revenue" - LAG("Total_revenue") OVER(
			ORDER BY "Year","Month"
		) AS "Difference"
	FROM "cte"
)
SELECT
	*,
	ROUND("Difference" * 100.0 / "Prev_revenue",2) AS "Growth_pct"
FROM "cte2"
ORDER BY "Year","Month";

-- ─────────────────────────────────────────────────────────────

-- Q13. Identify customers who have placed orders but never
--      completed a payment. Use LEFT JOIN and IS NULL.

SELECT
	ct."customer_id",
	ct."customer_name",
	ct."email",
	ct."city",
	COUNT(od."order_id") AS "Total_orders"
FROM "customers" ct
INNER JOIN "orders" od ON od."customer_id" = ct."customer_id"
LEFT JOIN "payments" pa ON pa."order_id" = od."order_id"
	AND pa."payment_status" = 'Completed'
WHERE pa."payment_id" IS NULL
GROUP BY ct."customer_id",ct."customer_name",ct."email",ct."city"
ORDER BY "Total_orders" DESC;

-- ─────────────────────────────────────────────────────────────

-- Q14. Find customers who placed their second order within
--      30 days of their first order. Use LAG() on order dates.

WITH "cte" AS (
	SELECT
		od."order_id",
		od."customer_id",
		ct."customer_name",
		od."order_date",
		LAG(od."order_date") OVER(
			PARTITION BY od."customer_id"
			ORDER BY od."order_date" ASC
		) AS "Previous_date"
	FROM "orders" od
	INNER JOIN "customers" ct ON ct."customer_id" = od."customer_id"
),
"cte2" AS (
	SELECT
		"order_id",
		"customer_id",
		"customer_name",
		"order_date",
		"Previous_date",
		("order_date" - "Previous_date") AS "Order_gap"
	FROM "cte"
)
SELECT
	"order_id",
	"customer_id",
	"customer_name",
	"Previous_date" AS "First_order_date",
	"order_date" AS "Second_order_date",
	"Order_gap" AS "Days_between_orders"
FROM "cte2"
WHERE "Order_gap" <= 30
AND "Previous_date" IS NOT NULL
ORDER BY "Order_gap" ASC;

-- ─────────────────────────────────────────────────────────────

-- Q15. For each customer find first order date, latest order date,
--      total orders, total spend, avg order value.
--      Segment into VIP, Regular, Occasional.

WITH "cte" AS (
	SELECT
		ct."customer_id",
		ct."customer_name",
		ct."city",
		MIN(od."order_date") AS "First_order_date",
		MAX(od."order_date") AS "Latest_order_date",
		COUNT(DISTINCT od."order_id") AS "Total_orders",
		SUM(oi."quantity" * oi."item_price") AS "Total_spend"
	FROM "customers" ct
	INNER JOIN "orders" od ON od."customer_id" = ct."customer_id"
	INNER JOIN "order_items" oi ON oi."order_id" = od."order_id"
	GROUP BY ct."customer_id",ct."customer_name",ct."city"
),
"cte2" AS (
	SELECT
		*,
		ROUND("Total_spend" / "Total_orders",2) AS "Avg_order_value",
		CASE
			WHEN "Total_spend" > 10000 THEN 'VIP'
			WHEN "Total_spend" BETWEEN 3000 AND 10000 THEN 'Regular'
			ELSE 'Occasional'
		END AS "Segment"
	FROM "cte"
)
SELECT
	"customer_id",
	"customer_name",
	"city",
	"First_order_date",
	"Latest_order_date",
	"Total_orders",
	"Total_spend",
	"Avg_order_value",
	"Segment"
FROM "cte2"
ORDER BY "Total_spend" DESC;
