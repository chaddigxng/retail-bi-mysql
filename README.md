# Enterprise Retail Analytics: Pure MySQL Implementation

A native MySQL Data Engineering project that transforms raw retail transaction data into a persistent, automated Business Intelligence (BI) environment. 

Rather than relying on one-off queries or external application wrappers, this project leverages **MySQL Views** and advanced SQL architecture to build a self-updating analytical layer directly within the database schema.

## Technical Architecture

* **Database Engine:** MySQL 8.0+
* **Core Concepts:** Common Table Expressions (CTEs), Window Functions (`NTILE`, `LAG`), native Date Mathematics (`DATEDIFF`, `TIMESTAMPDIFF`), and Virtual Views.
* **Design Philosophy:** By compiling analytical logic into `VIEWS`, the database acts as a real-time BI engine. As new raw data is inserted into the base table, the analytical reports automatically reflect the latest metrics without requiring script re-execution.

## Embedded Analytical Modules

The SQL schema provisions the following persistent analytics:

1. **`view_rfm_customer_segments`:** Automatically calculates Recency, Frequency, and Monetary scores using `NTILE()` window functions to bucket the customer base into actionable cohorts (e.g., *VIPs*, *At-Risk High Spenders*).
2. **`view_transaction_anomalies`:** Utilizes Mean Absolute Deviation algorithms via CTEs to flag statistical outliers in purchasing behavior.
3. **`view_cohort_retention`:** Tracks customer lifecycles by mapping transaction activity back to the user's initial purchase month, generating retention matrices.
4. **`view_shift_performance`:** Generates staffing optimization reports based on time-of-day traffic shifts.

## Getting Started & Execution

### Prerequisites
* MySQL Server 8.0+
* MySQL Workbench (or equivalent SQL Client)

### Installation & Workflow
1. **Schema Initialization:** Open `sql/retail_analytics_views.sql` in your SQL client and execute the Phase 1 block to create the `retail_db` database and the `retail_sales` table.
2. **Data Ingestion:** Use the MySQL Workbench *Table Data Import Wizard* to load the raw `data/retail_sales.csv` file into the newly created table.
3. **Compile Infrastructure:** Execute the remaining SQL script to compile the analytical `VIEWS`.
4. **Query the BI Layer:** You can now instantly access complex reports using simple select statements:
   ```sql
   SELECT * FROM view_rfm_customer_segments WHERE customer_segment = 'VIP Customer';
   SELECT * FROM view_transaction_anomalies;