-- ==============================================================================
-- RETAIL BI PIPELINE: PURE MYSQL IMPLEMENTATION
-- Architecture: Schema Creation & Persistent Analytical Views
-- ==============================================================================

-- 1. DATABASE & SCHEMA SETUP
CREATE DATABASE IF NOT EXISTS retail_db;
USE retail_db;

-- Drop table if it exists to allow clean re-runs
DROP TABLE IF EXISTS retail_sales;

-- Create the foundational table (Matches CSV headers)
CREATE TABLE retail_sales (
    transactions_id INT PRIMARY KEY,
    sale_date DATE,
    sale_time TIME,
    customer_id INT,
    gender VARCHAR(15),
    age INT,
    category VARCHAR(50),
    quantity INT,
    price_per_unit DECIMAL(10, 2),
    cogs DECIMAL(10, 2),
    total_sale DECIMAL(10, 2)
);

-- ==============================================================================
-- NOTE: AT THIS POINT, USE MYSQL WORKBENCH TO IMPORT YOUR CSV DATA INTO 
-- THE 'retail_sales' TABLE BEFORE QUERYING THE VIEWS BELOW.
-- ==============================================================================


-- 2. ANALYTICAL VIEWS SETUP

-- View 1: Anomaly Detection (Statistical Outliers)
CREATE OR REPLACE VIEW view_transaction_anomalies AS
WITH CategoryStats AS (
    SELECT 
        category, AVG(total_sale) as avg_sale,
        AVG(ABS(total_sale - (SELECT AVG(total_sale) FROM retail_sales))) as mad_sale
    FROM retail_sales 
    GROUP BY category
),
TransactionAnomalies AS (
    SELECT 
        r.transactions_id, r.sale_date, r.category, r.total_sale, c.avg_sale,
        CASE WHEN r.total_sale > (c.avg_sale + (c.mad_sale * 3)) THEN 1 ELSE 0 END as is_anomaly
    FROM retail_sales r 
    JOIN CategoryStats c ON r.category = c.category
)
SELECT * FROM TransactionAnomalies WHERE is_anomaly = 1;


-- View 2: RFM Customer Segmentation
CREATE OR REPLACE VIEW view_rfm_customer_segments AS
WITH CustomerBase AS (
    SELECT 
        customer_id,
        DATEDIFF((SELECT MAX(sale_date) FROM retail_sales), MAX(sale_date)) as recency_days,
        COUNT(DISTINCT transactions_id) as frequency,
        SUM(total_sale) as monetary_value
    FROM retail_sales 
    GROUP BY customer_id
),
RFMScores AS (
    SELECT 
        customer_id, recency_days, frequency, monetary_value,
        NTILE(4) OVER (ORDER BY monetary_value ASC) as m_score
    FROM CustomerBase
)
SELECT 
    customer_id, recency_days, frequency, monetary_value,
    CASE 
        WHEN m_score = 4 AND frequency >= 3 THEN 'VIP Customer'
        WHEN m_score >= 3 AND recency_days < 30 THEN 'Recent High-Spender'
        WHEN m_score = 4 AND recency_days > 90 THEN 'At-Risk VIP'
        ELSE 'Standard Customer'
    END as customer_segment
FROM RFMScores 
ORDER BY monetary_value DESC;


-- View 3: Cohort Analysis & Retention
CREATE OR REPLACE VIEW view_cohort_retention AS
WITH FirstPurchase AS (
    SELECT 
        customer_id, 
        DATE_FORMAT(MIN(sale_date), '%Y-%m-01') as cohort_month
    FROM retail_sales 
    GROUP BY customer_id
),
CohortActivity AS (
    SELECT 
        r.customer_id, f.cohort_month, 
        DATE_FORMAT(r.sale_date, '%Y-%m-01') as activity_month
    FROM retail_sales r 
    JOIN FirstPurchase f ON r.customer_id = f.customer_id
)
SELECT 
    cohort_month, activity_month, 
    COUNT(DISTINCT customer_id) as active_customers,
    TIMESTAMPDIFF(MONTH, STR_TO_DATE(cohort_month, '%Y-%m-%d'), STR_TO_DATE(activity_month, '%Y-%m-%d')) as months_since_first_purchase
FROM CohortActivity 
GROUP BY cohort_month, activity_month 
ORDER BY cohort_month, activity_month;


-- View 4: Store Shift Performance
CREATE OR REPLACE VIEW view_shift_performance AS
SELECT 
    sale_date,
    CASE 
        WHEN HOUR(sale_time) < 12 THEN 'Morning (00-11)'
        WHEN HOUR(sale_time) BETWEEN 12 AND 17 THEN 'Afternoon (12-17)'
        ELSE 'Evening (18-23)'
    END as store_shift,
    COUNT(transactions_id) as total_transactions,
    SUM(total_sale) as shift_revenue,
    ROUND(AVG(total_sale), 2) as average_basket_size
FROM retail_sales 
GROUP BY sale_date, store_shift 
ORDER BY total_transactions DESC;