/* =====================================================================
   HR EMPLOYEE ATTRITION: ANALYSIS QUERIES
   Database : HR_Analytics (SQL Server)
   Metric   : attrition_flag = 1 if the employee left, else 0
              Attrition rate = AVG(attrition_flag * 1.0)
   ===================================================================== */

USE HR_Analytics;


/* ---------------------------------------------------------------------
   1. HEADLINE KPIs
   FINDING: 1,470 employees, 237 left = 16.1% attrition.
            Average income is about 6,503 a month, average tenure 7.0 years.
   --------------------------------------------------------------------- */
SELECT COUNT(*)                                         AS employees,
       SUM(attrition_flag)                              AS left_company,
       ROUND(100.0 * AVG(attrition_flag * 1.0), 1)      AS attrition_rate_pct,
       ROUND(AVG(monthly_income * 1.0), 0)              AS avg_monthly_income,
       ROUND(AVG(years_at_company * 1.0), 1)            AS avg_years_at_company
FROM hr_clean;


/* ---------------------------------------------------------------------
   2. DRIVER SCAN: every dimension in one ranked table
   FINDING: The highest-risk segments are Sales Representatives (39.8%),
            employees under 25 (39.2%), first-year employees (34.9%),
            overtime workers (30.5%) and the under-3k income band (28.6%),
            each well above the 16.1% company average (see vs_company).
   Segments under 50 people are excluded to avoid noisy percentages.
   --------------------------------------------------------------------- */
WITH seg AS (
    SELECT 'department' AS dimension, department AS segment, attrition_flag FROM hr_clean
    UNION ALL SELECT 'job_role',        job_role,        attrition_flag FROM hr_clean
    UNION ALL SELECT 'overtime',        overtime,        attrition_flag FROM hr_clean
    UNION ALL SELECT 'tenure_band',     tenure_band,     attrition_flag FROM hr_clean
    UNION ALL SELECT 'income_band',     income_band,     attrition_flag FROM hr_clean
    UNION ALL SELECT 'age_group',       age_group,       attrition_flag FROM hr_clean
    UNION ALL SELECT 'business_travel', business_travel, attrition_flag FROM hr_clean
    UNION ALL SELECT 'marital_status',  marital_status,  attrition_flag FROM hr_clean
)
SELECT dimension,
       segment,
       COUNT(*)                                         AS headcount,
       SUM(attrition_flag)                              AS leavers,
       ROUND(100.0 * AVG(attrition_flag * 1.0), 1)      AS attrition_pct,
       ROUND(AVG(attrition_flag * 1.0)
             / (SELECT AVG(attrition_flag * 1.0) FROM hr_clean), 2) AS vs_company
FROM seg
GROUP BY dimension, segment
HAVING COUNT(*) >= 50
ORDER BY vs_company DESC;


/* ---------------------------------------------------------------------
   3. JOB ROLE: rate (risk) and share of all leavers (volume)
   FINDING: Sales Representatives have the highest rate (39.8%) but only
            33 leavers. Laboratory Technicians account for the most
            leavers (62, about 26% of all leavers), followed by Sales
            Executives (57) and Research Scientists (47). Rate and volume
            point to different priorities.
   --------------------------------------------------------------------- */
SELECT job_role,
       department,
       COUNT(*)                                         AS employees,
       SUM(attrition_flag)                              AS leavers,
       ROUND(100.0 * AVG(attrition_flag * 1.0), 1)      AS attrition_rate_pct,
       ROUND(100.0 * SUM(attrition_flag)
             / SUM(SUM(attrition_flag)) OVER (), 1)     AS pct_of_all_leavers,
       ROUND(AVG(monthly_income * 1.0), 0)              AS avg_monthly_income
FROM hr_clean
GROUP BY job_role, department
ORDER BY attrition_rate_pct DESC;


/* ---------------------------------------------------------------------
   4a. OVERTIME
   FINDING: Employees working overtime leave at 30.5% versus 10.4% for
            those who do not, roughly 2.9 times the rate.
   --------------------------------------------------------------------- */
SELECT CASE WHEN overtime = 'Yes' THEN 'Works overtime' ELSE 'No overtime' END AS overtime_group,
       COUNT(*)                                         AS employees,
       SUM(attrition_flag)                              AS leavers,
       ROUND(100.0 * AVG(attrition_flag * 1.0), 1)      AS attrition_rate_pct
FROM hr_clean
GROUP BY overtime
ORDER BY attrition_rate_pct DESC;


/* ---------------------------------------------------------------------
   4b. CONFOUNDER CHECK: does overtime still matter within each job level?
   FINDING: Yes. Overtime attrition is higher at every job level
            (Level 1: 52.6% vs 15.8%; Level 2: 17.8% vs 6.7%;
            Level 3: 20.6% vs 12.3%), so the overtime effect is not just
            a junior-staff artifact. Levels 4-5 have small cells, so
            read them with caution.
   --------------------------------------------------------------------- */
SELECT job_level,
       overtime,
       COUNT(*)                                         AS employees,
       ROUND(100.0 * AVG(attrition_flag * 1.0), 1)      AS attrition_rate_pct
FROM hr_clean
GROUP BY job_level, overtime
ORDER BY job_level, overtime;


/* ---------------------------------------------------------------------
   5. TENURE: when do people leave?
   FINDING: Attrition is front-loaded. 34.9% of employees in their first
            two years leave versus about 10-11% after five years or more.
   Uses the same tenure bands as the Power BI dashboard.
   --------------------------------------------------------------------- */
SELECT tenure_band,
       COUNT(*)                                         AS employees,
       SUM(attrition_flag)                              AS leavers,
       ROUND(100.0 * AVG(attrition_flag * 1.0), 1)      AS attrition_rate_pct
FROM hr_clean
GROUP BY tenure_band
ORDER BY tenure_band;


/* ---------------------------------------------------------------------
   6a. INCOME QUARTILES (NTILE splits employees into 4 equal-sized groups)
   FINDING: The lowest-paid quartile (up to about 2.9k a month) leaves at
            29.3% versus about 10-11% in the top two quartiles.
   Note: employee_id is a tie-breaker so equal incomes are split
         deterministically; the boundary value 2,911 appears at the top
         of Q1 and the bottom of Q2 for that reason.
   --------------------------------------------------------------------- */
WITH banded AS (
    SELECT monthly_income,
           attrition_flag,
           NTILE(4) OVER (ORDER BY monthly_income, employee_id) AS income_quartile
    FROM hr_clean
)
SELECT income_quartile,
       COUNT(*)                                         AS employees,
       MIN(monthly_income)                              AS min_income,
       MAX(monthly_income)                              AS max_income,
       SUM(attrition_flag)                              AS leavers,
       ROUND(100.0 * AVG(attrition_flag * 1.0), 1)      AS attrition_rate_pct
FROM banded
GROUP BY income_quartile
ORDER BY income_quartile;


/* ---------------------------------------------------------------------
   6b. CONFOUNDER CHECK: is it pay, or is it job level?
   FINDING: Income and job level are tightly linked (almost everyone under
            3k is Level 1). Within Level 1 the pay gap shrinks but
            remains (29.4% under 3k vs 19.1% at 3k-6k). Pay matters, but
            part of the headline gap is really a job-level effect.
   --------------------------------------------------------------------- */
SELECT job_level,
       income_band,
       COUNT(*)                                         AS employees,
       ROUND(100.0 * AVG(attrition_flag * 1.0), 1)      AS attrition_rate_pct
FROM hr_clean
GROUP BY job_level, income_band
ORDER BY job_level, income_band;


/* ---------------------------------------------------------------------
   7. JOB SATISFACTION
   FINDING: Employees with Low satisfaction leave at 22.8% versus 11.3%
            for Very High. The relationship is not perfectly smooth
            (Medium 16.4% is about equal to High 16.5%), so satisfaction is
            a secondary signal compared with overtime and tenure.
   --------------------------------------------------------------------- */
SELECT job_satisfaction,
       COUNT(*)                                         AS employees,
       ROUND(100.0 * AVG(attrition_flag * 1.0), 1)      AS attrition_rate_pct
FROM hr_clean
GROUP BY job_satisfaction
ORDER BY CASE job_satisfaction WHEN 'Low'    THEN 1
                               WHEN 'Medium' THEN 2
                               WHEN 'High'   THEN 3
                               ELSE 4 END;


/* ---------------------------------------------------------------------
   8. HIGH-RISK POCKET (exploratory): under 30 + overtime + under 3k income
   FINDING: 54 employees match this profile and 37 of them left (68.5%)
            versus 14.1% for everyone else. The group is only about 15.6%
            of all leavers, so it is a sharp pocket, not the whole problem.
   CAUTION: this combination was chosen after seeing earlier results, so
            treat it as exploratory, not as a predictive model.
   --------------------------------------------------------------------- */
WITH grouped AS (
    SELECT attrition_flag,
           CASE WHEN age < 30 AND overtime = 'Yes' AND monthly_income < 3000
                THEN 'Under 30 + overtime + under 3k income'
                ELSE 'Everyone else' END                AS employee_group
    FROM hr_clean
)
SELECT employee_group,
       COUNT(*)                                         AS employees,
       SUM(attrition_flag)                              AS leavers,
       ROUND(100.0 * AVG(attrition_flag * 1.0), 1)      AS attrition_rate_pct,
       ROUND(100.0 * SUM(attrition_flag)
             / SUM(SUM(attrition_flag)) OVER (), 1)     AS pct_of_all_leavers
FROM grouped
GROUP BY employee_group
ORDER BY attrition_rate_pct DESC;