CREATE DATABASE ecommerce_analysis;
USE ecommerce_analysis;
DESCRIBE ecommerce_sales;

CREATE TABLE ecommerce_sales (
    Invoice VARCHAR(20),
    StockCode VARCHAR(50),
    Description TEXT,
    Quantity INT,
    InvoiceDate DATETIME,
    Price DECIMAL(12,2),
    `Customer ID` INT,
    Country VARCHAR(100),
    Revenue DECIMAL(15,2)
); 

USE ecommerce_analysis;

ALTER TABLE ecommerce_sales
MODIFY COLUMN `Customer ID` VARCHAR(20) NULL;

SELECT COUNT(*) AS Imported_Rows
FROM ecommerce_sales;
TRUNCATE TABLE ecommerce_sales;
USE ecommerce_analysis;

TRUNCATE TABLE ecommerce_sales;
SHOW VARIABLES LIKE 'local_infile';



USE ecommerce_analysis;
SELECT DATABASE();
SHOW TABLES;
SELECT COUNT(*) FROM ecommerce_sales;
LOAD DATA LOCAL INFILE 'D:/Data_Analytics_Projects/Ecommerce_Customer_Analysis/Dataset/ecommerce_sales_cleaned.csv'
INTO TABLE ecommerce_analysis.ecommerce_sales
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(
    Invoice,
    StockCode,
    Description,
    Quantity,
    InvoiceDate,
    Price,
    @CustomerID,
    Country,
    Revenue,
    @YearMonth
)
SET `Customer ID` = NULLIF(TRIM(@CustomerID), '');
DESCRIBE ecommerce_sales;
-- DATA Checks -- 

SELECT
	COUNT(*) AS row_count,
    COUNT(DISTINCT Invoice) AS invoice_count,
    COUNT(DISTINCT `Customer ID`) AS customer_count,
    MIN(InvoiceDate) AS first_invoice_date,
    MAX(InvoiceDate) AS last_invoice_date,
    SUM(Invoice IS NULL) AS missing_invoice_rows,
    SUM(InvoiceDate IS NULL) AS missing_date_rows,
    SUM(`Customer ID` IS NULL) AS missing_customer_rows,
    SUM(ABS(COALESCE(Revenue, 0) - COALESCE(Quantity*Price, 0)) > 0.01) AS revenue_mismatch_row
FROM ecommerce_sales;

-- Inspecting Invoice prefixes and negative/zero rows before finalizing the 
-- treatement of returns. A C-prefixed invoice commonly indicates a cancellation. 

SELECT
	LEFT(Invoice, 1) AS invoice_prefix,
    COUNT(*) AS row_count,
    SUM(COALESCE(Revenue, Quantity*Price, 0)) AS revenue_sum,
    SUM(Quantity < 0) AS negative_quantity_rows,
    SUM(Price < 0) AS negative_price_rows
FROM ecommerce_sales
GROUP BY LEFT(Invoice, 1)
ORDER BY row_count DESC;

SELECT *
FROM ecommerce_sales
WHERE Invoice LIKE 'A%';
    
-- 1. KPI ANALYSIS -------
WITH sales AS (
	SELECT *
    FROM ecommerce_sales
    WHERE Invoice IS NOT NULL
    AND Invoice NOT LIKE 'C%'
    AND Quantity > 0
    AND Price > 0
    AND COALESCE(Description, '') <> 'Adjust bad debt'
)
SELECT 
	COUNT(DISTINCT Invoice) As total_orders,
    COUNT(DISTINCT `Customer ID`) AS unique_customers,
    SUM(Quantity) AS unit_sold,
    ROUND(SUM(COALESCE(Revenue, Quantity * Price)), 2) AS total_revenue,
    ROUND(SUM(COALESCE(Revenue, Quantity * Price)) / NULLIF(COUNT(DISTINCT Invoice), 0), 2) AS average_order_value,
    ROUND(SUM(Quantity) / NULLIF(COUNT(DISTINCT Invoice), 0), 2) AS average_units_per_order
FROM sales;

-- Returns/cancellations: report separately from sales KPIs. 

SELECT
	COUNT(DISTINCT Invoice) AS Return_or_cancel_invoices,
    SUM(ABS(Quantity)) AS units_returned_or_cancelled,
    ROUND(SUM(ABS(COALESCE(Revenue, Quantity * Price))), 2) AS return_or_cancel_value
    FROM ecommerce_sales
    WHERE Invoice LIKE 'C%'
		OR Quantity > 0
        OR Price > 0;
        
-- 2.MONTHLY REVENUE ANALYSIS -----
WITH monthly AS (
SELECT
	DATE_FORMAT(InvoiceDate, '%Y-%m-01') As month_start,
    SUM(COALESCE(Revenue, Quantity * Price)) AS revenue,
    COUNT(DISTINCT Invoice) AS orders,
    COUNT(DISTINCT `Customer ID`) AS customers
FROM ecommerce_sales
WHERE InvoiceDate IS NOT NULL
	AND Invoice NOT LIKE 'C%'
    AND Quantity > 0
    AND Price > 0
    AND COALESCE(Description, '') <> 'adjust bad debt'
GROUP BY DATE_FORMAT(InvoiceDate, '%Y-%m-01')
), trends AS (
SELECT *,
	LAG(revenue) OVER (ORDER BY month_start) AS previous_month_revenue
FROM monthly
)
SELECT
	month_start,
    ROUND(revenue, 2) AS revenue,
    orders,
    customers,
    ROUND(revenue/ NULLIF(orders, 0), 2) AS average_order_value,
    ROUND(100 * (revenue - previous_month_revenue) / NULLIF(previous_month_revenue, 0), 2) AS revenue_mom_change_pct
    FROM trends
    ORDER BY month_start;
    
    -- 3. PRODUCT ANALYSIS -- 
    SELECT
		stockcode,
        MAX(Description) AS product_description,
        SUM(Quantity) AS units_sold,
        COUNT(DISTINCT Invoice) AS orders,
        ROUND(SUM(COALESCE(Revenue, Quantity * Price)), 2) AS revenue,
        ROUND(SUM(COALESCE(Revenue, Quantity * Price)) / NULLIF(SUM(Quantity), 0),2) AS average_revenue_per_unit
        FROM ecommerce_sales
        WHERE Invoice IS NOT NULL
			AND Invoice NOT LIKE 'C%'
            AND Quantity > 0
            AND Price > 0
            AND COALESCE(Description, '') <> 'Adjust bad debt'
		GROUP BY StockCode
        ORDER BY revenue desc
        LIMIT 20;
        
-- Products with high volume but comparatively low revenue can also be useful. 
SELECT
	StockCode,
    MAX(Description) AS product_describtion,
    SUM(Quantity) AS units_sold,
    ROUND(SUM(COALESCE(Revenue, Quantity * Price)), 2) AS revenue
FROM ecommerce_sales
WHERE Invoice IS NOT NULL
	AND Invoice NOT LIKE 'C%'
    AND Quantity > 0
    AND Price > 0
    AND COALESCE( Description, '') <> 'Ajust bad debt'
GROUP BY StockCode
ORDER BY units_sold desc
LIMIT 20;

-- 4. COUNTRY-WISE ANALYSIS --
WITH country_sales AS (
	SELECT 
		Country,
        COUNT(DISTINCT Invoice) AS orders,
        COUNT(DISTINCT `Customer ID`) AS customers,
        SUM(Quantity) AS units_sold,
        SUM(COALESCE(Revenue, Quantity * Price)) AS revenue
	FROM ecommerce_sales
    WHERE Invoice IS NOT NULL
		AND Invoice NOT LIKE 'C%'
        AND Quantity > 0
        AND Price > 0
        AND COALESCE(Description, '') <> 'Ajust bad debt'
	GROUP BY Country
)
SELECT
	Country,
    orders,
    customers,
    units_sold,
    ROUND(revenue, 2) AS revenue,
    ROUND(revenue / NULLIF(SUM(revenue) OVER (), 0), 2) AS revenue_share_pct,
    DENSE_RANK() OVER (ORDER BY revenue DESC) AS revenue_rank
FROM country_sales
ORDER BY revenue DESC
LIMIT 10;

-- 5. CUSTOMER ANALYSIS --
SELECT
	`Customer ID` AS customer_id,
    COUNT(DISTINCT Invoice) AS orders,
    SUM(Quantity) AS units_bought,
    ROUND(SUM(COALESCE(Revenue, Quantity * Price)), 2) AS lifetime_revenue,
    ROUND(SUM(COALESCE(Revenue, Quantity * Price)) / NULLIF(COUNT(DISTINCT Invoice), 0), 2) AS average_orders_value,
    MIN(InvoiceDate) AS first_purchase,
    MAX(InvoiceDate) AS recent_purchase
FROM ecommerce_sales
WHERE `Customer ID` IS NOT NULL
	AND Invoice IS NOT NULL
    AND Invoice NOT LIKE 'C%'
    AND Quantity > 0
    AND Price > 0
    AND COALESCE(Description, '') <> 'Adjust bad debt'
GROUP BY `Customer ID`
ORDER BY lifetime_revenue DESC 
LIMIT 20;
			
-- 6. RFM ANALYSIS -- 
-- Snopshot date is one day after the latest transaction in this dataset. 
WITH sales AS ( 
	SELECT *
    FROM ecommerce_sales
    WHERE `Customer ID` IS NOT NULL
		AND Invoice IS NOT NULL
        AND Invoice NOT LIKE 'C%'
        AND Quantity > 0 
        AND Price > 0
        AND COALESCE(Description, '') <> 'adjust bad debt'
), customer_rfm AS (
	SELECT
		`Customer ID` AS customer_id,
        DATEDIFF((SELECT DATE_ADD(MAX(InvoiceDate), INTERVAL 1 DAY) FROM sales), MAX(InvoiceDate)) AS recency_days,
        COUNT(DISTINCT Invoice) AS frequency_orders,
        SUM(COALESCE(Revenue, Quantity * Price)) AS monetary_value
	FROM sales
    GROUP BY `Customer ID`
), scored AS (
	SELECT *,
		NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,
		NTILE(5) OVER (ORDER BY frequency_orders DESC) AS f_score,
		NTILE(5) OVER (ORDER BY monetary_value DESC) AS m_score
	FROM customer_rfm
)
SELECT
	customer_id,
    recency_days,
    frequency_orders,
    ROUND(monetary_value, 2) AS monetary_value,
    r_score,
    f_score,
    m_score,
    CONCAT(r_score, f_score, m_score) AS rfm_code,
    CASE
		WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
        WHEN r_score >= 3 AND f_score >= 4  THEN 'Loyal Customers'
        WHEN r_score >= 4 AND f_score <= 2 THEN 'Recent Customers'
        WHEN r_score <= 2 AND f_score >=3 THEN 'At Risk'
        WHEN r_score = 1 AND f_score = 1 THEN 'Lost / Low Engagement'
        ELSE 'Needs Attention'
	END AS customer_segment
FROM scored
ORDER BY r_score DESC, f_score DESC, m_score DESC;

-- * TOP PRODUCT PER MONTH * --
WITH product_month AS ( 
	SELECT 
		DATE_FORMAT(InvoiceDate, '%Y-%m-01') AS month_start,
        StockCode,
        MAX(Description) AS product_description,
        SUM(COALESCE(Revenue, Quantity * Price)) AS revenue
	FROM ecommerce_sales
    WHERE InvoiceDate IS NOT NULL
		AND Invoice IS NOT NULL
        AND Invoice NOT LIKE 'C%'
        AND Quantity > 0
        AND Price > 0
        AND COALESCE(Description, '') <> 'Adjust bad debt'
	GROUP BY DATE_FORMAT(InvoiceDate, '%Y-%m-01'), StockCode
), ranked AS (
	SELECT *,
		ROW_NUMBER() OVER (PARTITION BY month_start ORDER BY revenue DESC) AS product_rank
	FROM product_month
)
SELECT month_start, StockCode, product_description, ROUND(revenue, 2) AS revenue
FROM ranked
WHERE product_rank = 1
ORDER BY month_start;

-- *CUSTOMERS ABOVE AVERAGE LIFETIME SPEND* --
WITH customer_spend AS (
	SELECT 	`Customer ID` AS customer_id,
		SUM(COALESCE(Revenue, Quantity * Price)) AS lifetime_revenue
	FROM ecommerce_sales
    WHERE `Customer ID` IS NOT NULL
		AND Invoice NOT LIKE 'C%'
        AND Quantity > 0
        AND Price > 0
        AND COALESCE(Description, '') <> 'Adjust bad debt'
	GROUP BY `Customer ID`
)
SELECT customer_id, ROUND(lifetime_revenue, 2) AS lifetime_revenue
FROM customer_spend
WHERE lifetime_revenue > (SELECT AVG(lifetime_revenue) FROM customer_spend)
ORDER BY lifetime_revenue DESC;

