# HR Employee Attrition Analysis

**An end-to-end analysis of why employees leave, built with SQL Server and Power BI. It finds that overtime, early tenure and a few specific roles drive attrition, and turns that into retention recommendations for HR leadership.**

---

## Business problem

HR leadership wants to know **who is leaving and why**, so they can decide **where to focus retention effort**.

Questions this project answers:

1. What is the overall attrition rate?
2. Which departments, roles and employee groups lose the most people?
3. Do overtime, tenure, pay or job level drive attrition?
4. Which drivers are real, and which only reflect something else (for example, a pay effect that is really a job-level effect)?

---

## Key findings

| # | Finding | Evidence |
|---|---|---|
| 1 | **Overall attrition is 16.1%** | 237 of 1,470 employees left |
| 2 | **Overtime is the strongest factor the company can control** | 30.5% attrition with overtime vs 10.4% without (about 2.9x). 53.6% of leavers worked overtime, versus 28.3% of all employees |
| 3 | **The overtime effect is not a seniority artifact** | Higher at every job level, for example Level 1: 52.6% vs 15.8%; Level 2: 17.8% vs 6.7% |
| 4 | **Attrition is front-loaded** | 34.9% for employees with 0-1 years at the company, falling to about 10-11% after 5 years. 43% of leavers had 2 years or less |
| 5 | **Risk is concentrated in specific roles** | Sales Representative 39.8%, Laboratory Technician 23.9%, Human Resources 23.1%, Sales Executive 17.5% |
| 6 | **Rate and volume point to different priorities** | R&D has the lowest rate (13.8%) but 56.1% of all leavers (133 people), because it is the largest department. Sales is 20.6% and HR 19.0% |
| 7 | **Pay matters, but part of the effect is really job level** | Employees earning under 3k a month leave at 28.6%, almost all at Level 1. Within Level 1 the gap shrinks but remains (29.4% under 3k vs 19.1% at 3k-6k) |

**Tested, no clear pattern:** years since last promotion (18.9%, 14.7%, 10.1%, 16.3% across bands) and gender (14.8% female vs 17.0% male).

---

## Dashboard

The Power BI report has two pages.

**Overview** shows the headline KPIs and the three headline cuts: tenure, department and overtime.

![Overview](screenshots/Overview.png)

**Risk Drivers** shows where the risk is concentrated: job role, the job level by overtime matrix, each department's share of leavers, and the attrition curve by years at company.

![Risk Drivers](screenshots/Risk_drivers.png)

Design choices:
- Orange means "above the company average (16.1%)" on every chart, and grey means at or below it.
- Every chart includes the company average as a reference, and tooltips show headcount so small groups are visible.
- Slicers for department and job level on the Overview page.

---

## Dataset

- **Source:** IBM HR Analytics Employee Attrition & Performance sample dataset (`WA_Fn-UseC_-HR-Employee-Attrition.csv`). 
- **Size:** 1,470 employees, 35 columns.
- **Nature:** a fictional sample dataset commonly used for practice, so the findings illustrate the method and are not conclusions about a real company.

---

## Tools and skills

| Tool | Used for |
|---|---|
| **SQL Server (SSMS)** | Data audit, cleaning, feature engineering, all analysis queries |
| **Power BI Desktop** | Data model, DAX measures, two-page interactive dashboard |
| **GitHub** | Version control and documentation |

Skills demonstrated: data quality auditing, SQL (CTEs, window functions, `NTILE`, conditional aggregation, `UNION ALL` driver scan), confounder checks, KPI design with DAX, dashboard design, and turning findings into recommendations.

---

## Approach

### 1. Audit and clean (SQL)

The raw file was loaded into `hr_raw` and never edited. All changes were made in a copy, `hr_clean`.

| Check | Result |
|---|---|
| Rows and columns | 1,470 rows, 35 columns |
| Nulls | None |
| Duplicate rows or duplicate employee IDs | None |
| Impossible values (negative or inconsistent tenure, age under 18) | None |
| Inconsistent category labels | None |

The data was already clean, so the cleaning log is short and honest:

| # | Action |
|---|---|
| 1 | Validated nulls, duplicates, label consistency, impossible values and logical rules (0 issues) |
| 2 | Dropped constant columns: `EmployeeCount`, `Over18`, `StandardHours` |
| 3 | Excluded `DailyRate`, `HourlyRate` and `MonthlyRate`. They are undocumented, so `MonthlyIncome` is used for all pay analysis |
| 4 | Kept 21 analysis columns and dropped the rest as redundant or low signal |
| 5 | Decoded 1-4 survey codes (job satisfaction, work-life balance) into labels |
| 6 | Engineered `attrition_flag` (1/0), plus age, income and tenure bands, with helper sort columns so bands display in order |
| 7 | Shortened department and job role labels (for example R&D, Sales Rep) in Power Query for display |

### 2. Analyze (SQL)

`sql/02_attrition_analysis.sql` holds ten queries, each with a one-line finding in a comment:

1. Headline KPIs
2. One-query driver scan across eight dimensions, ranked against the company average
3. Job role: rate and share of all leavers (window function)
4. Overtime, plus a **confounder check** of overtime by job level
5. Tenure
6. Income quartiles (`NTILE`), plus a **confounder check** of income by job level
7. Job satisfaction
8. An exploratory high-risk pocket: under 30, working overtime, earning under 3k (54 employees, 37 of whom left)

Segments under 50 people are excluded from rankings, and rates are always read next to headcount.

### 3. Visualize (Power BI)

Five DAX measures drive the whole report:

| Measure | Definition |
|---|---|
| Headcount | `COUNTROWS(hr_clean)` |
| Leavers | `SUM(attrition_flag)` |
| Attrition Rate | Leavers divided by Headcount |
| Company Attrition Rate | Attrition rate ignoring all filters (the benchmark line) |
| Early Leaver Share | Share of leavers with 2 years or less at the company |

---

## Recommendations

1. **Review workload and overtime in Sales and Laboratory roles.** Overtime lifts attrition at every level, and these roles have the highest rates.
2. **Strengthen onboarding and 90-day check-ins.** Attrition peaks in years 0-1 at about 35%, and 43% of leavers go within 2 years.
3. **Review Level 1 pay and progression.** Low pay is a risk factor, though part of the pay effect is really a job-level effect.
4. **Size retention efforts by volume as well as rate.** R&D has the lowest rate but the most leavers.

---

## Limitations

- **Sample data.** The dataset is fictional, so results show the method rather than real-world facts.
- **Snapshot, not a time series.** There are no exit dates, so the report cannot show attrition trends over time or a true annual rate. "Attrition rate" here means the share of the 1,470 records marked as having left.
- **Correlation, not causation.** The analysis identifies associations and checks the main confounders, but does not prove cause.
- **Small groups.** Human Resources has 63 employees, and the overtime cells at Levels 4 and 5 hold 33 and 18 people, so those rates are less stable. Headcount is shown beside rates for that reason.
- **Tenure curve limited to years 0-10.** Later years have too few employees for a reliable rate.
- **The high-risk pocket is exploratory.** It was chosen after seeing earlier results, and covers about 15.6% of all leavers, so it is not a predictive model.
- **Pay and job level overlap.** Almost everyone under 3k is Level 1, so the pay effect cannot be fully separated from level.

---

## Repository structure

```
HR_Attriton_Analysis_Project/
├── README.md
├── data/
│   ├── raw
│   └── cleaned
├── sql/
│   ├── 01_audit_&_clean.sql
│   └── 02_attrition_analysis.sql
├── powerbi/
│   └── hr_attrition_dashboard.pbix
└── screenshots/
    ├── Overview.png
    └── Risk_drivers.png
```

---

## How to reproduce

1. Create a database named `hr_analytics` in SQL Server.
2. Load the CSV into a table called `hr_raw` (use `BULK INSERT` with `FIRSTROW = 2`, because the file starts with a hidden BOM character).
3. Run `sql/01_audit_&_clean.sql` to build `hr_clean`.
4. Run `sql/02_attrition_analysis.sql` one query at a time and compare against the findings above. Query 1 should return **1,470 employees, 237 leavers, 16.1%**.
5. Open `powerbi/hr_attrition_dashboard.pbix`, point the data source at your `hr_analytics.hr_clean` table, and refresh.

---

## Author

**Mohammed Hasan**
Aspiring Data Analyst | SQL | Power BI

This project is part of my Data Analytics portfolio, demonstrating practical skills in data cleaning, data analysis and dashboard development.
