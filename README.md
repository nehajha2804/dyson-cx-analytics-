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
├── 01_schema_and_data.sql      
├── 02_generate_data.py         
├── 03_analytics_queries.sql    
├── 04_dashboard.html           
├── dyson_nps_data.csv          
└── README.md                   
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


*Project by Neha Jha
https://github.com/nehajha2804/dyson-cx-analytics-.git*
