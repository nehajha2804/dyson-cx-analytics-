# Dyson Customer Experience Analytics
## NPS & Feedback Intelligence Platform
### Portfolio Project — Data Analyst Internship Application

---

## Project Overview

A full end-to-end data analytics project analysing **12,000 customer feedback records** across Dyson's product portfolio, 8 global markets, and 6 sales channels. Built to demonstrate production-level SQL, data modelling, and Power BI skills relevant to a data analyst role at Dyson.

**Skills demonstrated:** PostgreSQL · Advanced SQL · Window Functions · CTEs · Star Schema · ETL · Power BI DAX · Data Storytelling

---

## Business Questions Answered

| # | Question | SQL Technique |
|---|----------|--------------|
| 1 | What is our current NPS with statistical confidence? | Aggregates, confidence intervals |
| 2 | Is NPS improving month-over-month? | Window functions, rolling averages |
| 3 | Which products are underperforming vs the portfolio? | RANK(), PERCENT_RANK(), NTILE() |
| 4 | Which market × channel combinations drive highest NPS? | FILTER aggregates, pivot-style query |
| 5 | Do loyal customers score us higher than new ones? | Cohort analysis, weighted averages |
| 6 | What is the root cause of detractor scores? | Root cause prioritisation matrix |
| 7 | What is the revenue impact of our NPS score? | Business translation (Bain framework) |

---

## Files

```
dyson_project/
├── 01_schema_and_data.sql      PostgreSQL schema — normalised OLTP design
├── 02_generate_data.py         Synthetic data generator (12,000 records)
├── 03_analytics_queries.sql    8 advanced SQL queries with comments
├── 04_dashboard.html           Interactive Power BI-style dashboard
├── dyson_nps_data.csv          Generated dataset
└── README.md                   This file
```


## Key Findings (from synthetic dataset)

- **Overall NPS: +9** — Healthy but below Dyson's premium brand potential
- **Airwrap Styler** leads the portfolio at NPS +28 (Hair Care dominates)
- **V8 Origin** is the weakest vacuum at NPS -4 (value perception drives detractors)
- **dyson.com** outperforms Amazon by ~12 NPS points (DTC advocacy advantage)
- **Loyal customers** score 18 points higher than New customers on average
- **Root cause of detractor scores**: Value for Money is the #1 pain point across all categories
- **Estimated revenue at risk** from detractors: £2.1M (Bain referral model)

---

## Database Design Decisions

**Why PostgreSQL over MySQL here?**
- `GENERATED ALWAYS AS` computed columns for `respondent_class` (Promoter/Passive/Detractor)
- `FILTER` aggregate clauses for clean pivot-style queries
- `MATERIALIZED VIEW` with `CONCURRENTLY` refresh for Power BI performance
- Native `gen_random_uuid()` for customer anonymisation
- `generate_series()` for dimension table population

**Schema normalisation:**
- 3NF design separates markets, channels, products, customers, and surveys
- Foreign key constraints ensure referential integrity
- Composite indexes tuned for Power BI slice-and-dice patterns

---

## Power BI Report Structure

| Page | Visuals | DAX Measures |
|------|---------|--------------|
| Overview | NPS gauge, response donut, KPI cards | NPS Score, Promoter %, Rolling 3M NPS |
| Product Deep Dive | Ranked bar chart, scatter (price vs NPS) | Product NPS, Quartile rank |
| Market Heatmap | Filled map, matrix table | Market NPS, Resolution Rate |
| Trend Analysis | Line chart with rolling avg, YoY comparison | MoM Change, YoY Delta |
| Detractor Drilldown | Root cause matrix, priority heatmap | Priority Score, Pain Point |

---

## Resume Bullet Points (copy-paste ready)

> **Dyson CX Analytics** | SQL · PostgreSQL · Power BI · Python
> - Designed a normalised PostgreSQL schema capturing 12,000 NPS survey records across 12 products, 8 markets, and 6 channels
> - Wrote 8 advanced SQL queries using window functions (RANK, PERCENT_RANK, LAG, rolling AVG), CTEs, and conditional aggregates to surface actionable product and market insights
> - Built a materialised view pre-aggregating 15 dimensions for sub-second Power BI DirectQuery performance
> - Identified value-for-money as the primary detractor pain point, estimating £2.1M revenue at risk using the Bain referral model
> - Delivered an interactive dashboard with dynamic filtering across time, market, channel, and customer segment

---

*Project by Neha Jha· add github handle*
