# SQL-First Business Database and KPI Reporting

**A normalised sales database and the SQL reporting layer that sits on top of it**, the kind of backend real KPI dashboards run on, rather than analysis of a single flat CSV. Results are presented in Excel and Power BI.

> **Data note.** The dataset is synthetic. I generated it for this project: 900 customers, 18 sales reps across 5 regions, 140 products in 8 categories, and 6,200 orders (about 11,700 line items) over 24 months, with growing volume, seasonality and a return and cancellation rate of about 12%. Figures are illustrative, not a real company's data.

![Power BI dashboard](images/powerbi-dashboard.png)

## Headline results

| Measure | Value |
|---|---|
| Revenue (completed orders) | Rs. 50.77M |
| Margin | 40.2% |
| Orders: completed / returned / cancelled | 5,444 / 443 / 313 |
| Return rate (returned / all orders) | 7.15% |
| Monthly revenue, Jan 2022 to Dec 2023 | Rs. 9.7L to Rs. 28.2L (+191.7%), after a Nov 2023 peak of Rs. 43.1L |

| Region | Revenue | Orders | Customers |
|---|---|---|---|
| North | Rs. 11.66M | 1,277 | 210 |
| East | Rs. 10.16M | 1,057 | 175 |
| South | Rs. 9.92M | 1,073 | 184 |
| Central | Rs. 9.70M | 1,018 | 163 |
| West | Rs. 9.34M | 1,019 | 166 |

**A ranking can hide structure.** Company-wide, Rep 05 looks like a star: Rs. 10.16M, about 2.1 times the number two rep. Ranked within region, the picture changes. Rep 05 is the only rep assigned to the East region, so that revenue is the whole region's. A company-wide leaderboard hides that single-person dependency. (The assignment comes from how the synthetic data was generated.)

Return rate by category, counted per line item, ranges from 6.4% (Sports & Fitness) to 8.0% (Apparel).

Full write-up: [docs/KPI_Reporting_CaseStudy.docx](docs/KPI_Reporting_CaseStudy.docx).

## What is in this repository

| Path | Contents |
|---|---|
| [sql/kpi-analysis.sql](sql/kpi-analysis.sql) | Reporting view and all KPI queries |
| [data/report-database.db](data/report-database.db) | SQLite database, 6 tables |
| [workbooks/KPI_Reporting_Dashboard.xlsx](workbooks/KPI_Reporting_Dashboard.xlsx) | Results tables and charts (values pasted from the SQL output) |
| [powerbi/kpi-reporting.pbix](powerbi/kpi-reporting.pbix) | Power BI report |
| [docs/](docs/) | Case study (Word) and a PDF export of the Power BI report |

## Schema

```
regions -> employees (sales reps)
regions -> customers
customers, employees -> orders -> order_items -> products
```

Built and queried in SQLite with standard SQL, so it ports to MySQL, Postgres or SQL Server.

## SQL techniques

- A 5-table join into one order-line revenue view (the reporting grain)
- `RANK()` company-wide and `RANK() OVER (PARTITION BY region)` for rep leaderboards
- `ROW_NUMBER() OVER (PARTITION BY category)` for the top 3 products per category
- Running total, 3-month moving average and `LAG()` month-over-month growth
- Return rate computed on all orders, not only completed ones

### Workbook tabs

Monthly Sales, Rep Performance, Top Products, Region Performance, Category Quality and a Dashboard. The tabs hold pasted query results and do not recalculate.

## Run the SQL yourself

Python 3 is enough. This works on an in-memory copy, so the database file is not modified.

```python
import sqlite3

src = sqlite3.connect("data/report-database.db")
con = sqlite3.connect(":memory:")
src.backup(con)
con.executescript(open("sql/kpi-analysis.sql", encoding="utf-8").read())

print(con.execute("SELECT COUNT(*) FROM vw_order_line_revenue").fetchone())
```

## Limits

- Synthetic data, so the regional and rep patterns come from how it was generated.
- The Excel workbook holds pasted results.

## Skills shown

Relational schema design, multi-table joins, window functions, KPI definition, Excel and Power BI reporting.

*By Srajan Choudhary.*
