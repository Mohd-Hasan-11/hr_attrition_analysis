CREATE DATABASE hr_analytics;

USE hr_analytics;


CREATE TABLE hr_raw (
    Age INT, Attrition VARCHAR(3), BusinessTravel VARCHAR(30), DailyRate INT,
    Department VARCHAR(50), DistanceFromHome INT, Education INT, EducationField VARCHAR(30),
    EmployeeCount INT, EmployeeNumber INT, EnvironmentSatisfaction INT, Gender VARCHAR(10),
    HourlyRate INT, JobInvolvement INT, JobLevel INT, JobRole VARCHAR(40),
    JobSatisfaction INT, MaritalStatus VARCHAR(15), MonthlyIncome INT, MonthlyRate INT,
    NumCompaniesWorked INT, Over18 VARCHAR(1), OverTime VARCHAR(3), PercentSalaryHike INT,
    PerformanceRating INT, RelationshipSatisfaction INT, StandardHours INT, StockOptionLevel INT,
    TotalWorkingYears INT, TrainingTimesLastYear INT, WorkLifeBalance INT, YearsAtCompany INT,
    YearsInCurrentRole INT, YearsSinceLastPromotion INT, YearsWithCurrManager INT
);


BULK INSERT hr_raw
FROM 'C:\Users\mohdh\Downloads\WA_Fn-UseC_-HR-Employee-Attrition.csv'  
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', FIELDTERMINATOR = ',');

-- Validate (rows count after import)
SELECT COUNT(*) AS total_rows,
       SUM(CASE WHEN Attrition='Yes' THEN 1 ELSE 0 END) AS leavers,
       ROUND(100.0*SUM(CASE WHEN Attrition='Yes' THEN 1 ELSE 0 END)/COUNT(*),2) AS attrition_pct
FROM hr_raw;


-- DATA CLEANING (create new clean table and keeps only useful columns)
SELECT
    EmployeeNumber                          AS employee_id,
    Age                                     AS age,
    CASE WHEN Age < 25 THEN 'Under 25'
         WHEN Age < 35 THEN '25-34'
         WHEN Age < 45 THEN '35-44'
         WHEN Age < 55 THEN '45-54'
         ELSE '55+' END                     AS age_group,
    Gender                                  AS gender,
    MaritalStatus                           AS marital_status,
    Department                              AS department,
    JobRole                                 AS job_role,
    JobLevel                                AS job_level,
    BusinessTravel                          AS business_travel,
    DistanceFromHome                        AS distance_from_home,
    MonthlyIncome                           AS monthly_income,
    CASE WHEN MonthlyIncome < 3000 THEN 'Under 3k'
         WHEN MonthlyIncome < 6000 THEN '3k-6k'
         WHEN MonthlyIncome < 10000 THEN '6k-10k'
         ELSE '10k+' END                 AS income_band,
    OverTime                                AS overtime,
    StockOptionLevel                        AS stock_option_level,
    YearsAtCompany                          AS years_at_company,
    CASE WHEN YearsAtCompany < 2 THEN '0-1 yrs'
         WHEN YearsAtCompany < 5 THEN '2-4 yrs'
         WHEN YearsAtCompany < 10 THEN '5-9 yrs'
         ELSE '10+ yrs' END              AS tenure_band,
    YearsSinceLastPromotion                 AS years_since_promotion,
    CASE JobSatisfaction WHEN 1 THEN 'Low' WHEN 2 THEN 'Medium'
         WHEN 3 THEN 'High' WHEN 4 THEN 'Very High' END AS job_satisfaction,
    CASE WorkLifeBalance WHEN 1 THEN 'Bad' WHEN 2 THEN 'Good'
         WHEN 3 THEN 'Better' WHEN 4 THEN 'Best' END    AS work_life_balance,
    Attrition                               AS attrition,
    CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END       AS attrition_flag
INTO hr_clean
FROM hr_raw;


-- VALIDATE
SELECT COUNT(*) AS total_rows,                -- 1470
       SUM(attrition_flag) AS leavers,        -- 237
       COUNT(*) - COUNT(job_satisfaction) AS unmapped_js,   -- 0
       COUNT(*) - COUNT(work_life_balance) AS unmapped_wlb  -- 0
FROM hr_clean;