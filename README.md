SQL-First Business Database & KPI Reporting System
By Srajan Choudhary

PURPOSE
Demonstrates a normalized relational schema and a full SQL reporting layer built on top of it - the kind
of backend a company's real KPI dashboards actually run on, rather than analysis done on a flat CSV.

SCHEMA (6 tables, normalized)
regions -> employees (sales reps), regions -> customers, customers/employees -> orders -> order_items -> products
Built and queried in SQLite (business.db) using only standard SQL - portable to MySQL/Postgres/SQL Server.

DATA SOURCE
This sandbox cannot reach external data sources, so a synthetic dataset was generated: 900 customers, 18
sales reps across 5 regions, 140 products across 8 categories, 6,200 orders / ~11,700 line items over 24
months. Patterns are realistic (growing order volume, seasonality, ~12% return/cancellation rate) but
figures are illustrative, not a real company's data.

SQL TECHNIQUES DEMONSTRATED (see analysis.sql)
- 5-table JOIN to build a single order-line-revenue view (the reporting 'grain')
- RANK() and RANK() ... PARTITION BY for sales rep leaderboards (company-wide AND within-region)
- ROW_NUMBER() ... PARTITION BY for top-3-products-per-category (a very common real-world + interview pattern)
- Window functions for running total revenue, 3-month moving average, and LAG()-based MoM growth %
- Aggregation across the full (not just completed) orders table to compute return-rate quality metrics

TABS
Monthly Sales      - revenue, running total, 3-mo moving average, MoM growth
Rep Performance    - company-wide and within-region sales rep ranking
Top Products       - top 3 products per category by revenue
Region Performance - revenue, margin %, orders, customers by region
Category Quality   - return rate by product category
Dashboard          - all KPIs and charts in one view
