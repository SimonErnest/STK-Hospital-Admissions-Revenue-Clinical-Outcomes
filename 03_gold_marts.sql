-- 03_gold_marts.sql
-- STK Hospital lakehouse — Gold layer
-- Six analytics marts built from workspace.silver.hospital_admissions_clean.
-- All marts reconcile exactly to silver revenue: $8,480,463,466.99.

CREATE SCHEMA IF NOT EXISTS workspace.gold;

-- 1) Monthly trend mart: one row per month x department (powers time-series charts)
--    552 rows = 46 months x 12 departments
CREATE OR REPLACE TABLE workspace.gold.gold_monthly_dept_trends AS
SELECT
  CAST(date_trunc('MONTH', admission_date) AS DATE) AS admission_month,
  department,
  COUNT(*) AS total_admissions,
  COUNT(DISTINCT patient_id) AS unique_patients,
  SUM(total_charges_usd) AS total_revenue_usd,
  ROUND(AVG(total_charges_usd), 2) AS avg_charge_usd,
  ROUND(AVG(length_of_stay_days), 2) AS avg_los_days,
  ROUND(AVG(CASE WHEN readmitted_30d IS TRUE THEN 100.0 WHEN readmitted_30d IS FALSE THEN 0.0 END), 2) AS readmission_rate_pct,
  COUNT_IF(discharge_disposition = 'Deceased') AS deceased_count
FROM workspace.silver.hospital_admissions_clean
WHERE admission_date IS NOT NULL
GROUP BY admission_month, department;

-- 2) Department scorecard: rank departments by revenue, LOS, outcomes (12 rows)
CREATE OR REPLACE TABLE workspace.gold.gold_department_scorecard AS
SELECT
  department,
  COUNT(*) AS total_admissions,
  COUNT(DISTINCT patient_id) AS unique_patients,
  COUNT(DISTINCT attending_physician) AS physicians,
  SUM(total_charges_usd) AS total_revenue_usd,
  ROUND(AVG(total_charges_usd), 2) AS avg_charge_usd,
  ROUND(AVG(length_of_stay_days), 2) AS avg_los_days,
  ROUND(AVG(CASE WHEN readmitted_30d IS TRUE THEN 100.0 WHEN readmitted_30d IS FALSE THEN 0.0 END), 2) AS readmission_rate_pct,
  ROUND(AVG(CASE WHEN discharge_disposition = 'Deceased' THEN 100.0 ELSE 0.0 END), 2) AS mortality_rate_pct,
  ROUND(AVG(satisfaction_score), 2) AS avg_satisfaction,
  COUNT_IF(discharge_date < admission_date) AS suspect_date_rows
FROM workspace.silver.hospital_admissions_clean
GROUP BY department
ORDER BY total_revenue_usd DESC;

-- 3) Physician scorecard: per physician x department (684 rows)
CREATE OR REPLACE TABLE workspace.gold.gold_physician_scorecard AS
SELECT
  attending_physician,
  department,
  COUNT(*) AS total_admissions,
  COUNT(DISTINCT patient_id) AS unique_patients,
  SUM(total_charges_usd) AS total_revenue_usd,
  ROUND(AVG(total_charges_usd), 2) AS avg_charge_usd,
  ROUND(AVG(length_of_stay_days), 2) AS avg_los_days,
  ROUND(AVG(CASE WHEN readmitted_30d IS TRUE THEN 100.0 WHEN readmitted_30d IS FALSE THEN 0.0 END), 2) AS readmission_rate_pct,
  ROUND(AVG(satisfaction_score), 2) AS avg_satisfaction,
  COUNT_IF(discharge_disposition = 'Deceased') AS deceased_count
FROM workspace.silver.hospital_admissions_clean
WHERE attending_physician IS NOT NULL
GROUP BY attending_physician, department
ORDER BY total_revenue_usd DESC;

-- 4) Diagnosis analysis: ICD-10 level outcomes and revenue (13 rows)
CREATE OR REPLACE TABLE workspace.gold.gold_diagnosis_analysis AS
SELECT
  diagnosis_code,
  MAX(diagnosis_desc) AS diagnosis_desc,
  COUNT(*) AS case_count,
  SUM(total_charges_usd) AS total_revenue_usd,
  ROUND(AVG(total_charges_usd), 2) AS avg_charge_usd,
  ROUND(AVG(length_of_stay_days), 2) AS avg_los_days,
  ROUND(AVG(age), 1) AS avg_age,
  ROUND(AVG(CASE WHEN readmitted_30d IS TRUE THEN 100.0 WHEN readmitted_30d IS FALSE THEN 0.0 END), 2) AS readmission_rate_pct,
  ROUND(AVG(CASE WHEN discharge_disposition = 'Deceased' THEN 100.0 ELSE 0.0 END), 2) AS mortality_rate_pct
FROM workspace.silver.hospital_admissions_clean
WHERE diagnosis_code IS NOT NULL
GROUP BY diagnosis_code
ORDER BY case_count DESC;

-- 5) Payer mix mart: revenue by insurance x month (368 rows)
CREATE OR REPLACE TABLE workspace.gold.gold_payer_monthly_mix AS
SELECT
  CAST(date_trunc('MONTH', admission_date) AS DATE) AS admission_month,
  insurance,
  COUNT(*) AS total_admissions,
  SUM(total_charges_usd) AS total_revenue_usd,
  ROUND(AVG(total_charges_usd), 2) AS avg_charge_usd,
  ROUND(AVG(CASE WHEN readmitted_30d IS TRUE THEN 100.0 WHEN readmitted_30d IS FALSE THEN 0.0 END), 2) AS readmission_rate_pct
FROM workspace.silver.hospital_admissions_clean
WHERE admission_date IS NOT NULL AND insurance IS NOT NULL
GROUP BY admission_month, insurance;

-- 6) Patient value cohorts: patient-level view with age bands (38,303 rows)
CREATE OR REPLACE TABLE workspace.gold.gold_patient_value_cohorts AS
SELECT
  patient_id,
  MAX(patient_name) AS patient_name,
  MAX(age) AS age,
  CASE
    WHEN MAX(age) IS NULL THEN 'Unknown'
    WHEN MAX(age) < 18 THEN '0-17'
    WHEN MAX(age) < 35 THEN '18-34'
    WHEN MAX(age) < 50 THEN '35-49'
    WHEN MAX(age) < 65 THEN '50-64'
    WHEN MAX(age) < 75 THEN '65-74'
    ELSE '75+'
  END AS age_band,
  MAX(sex) AS sex,
  MAX(insurance) AS insurance,
  COUNT(*) AS total_admissions,
  MIN(admission_date) AS first_admission,
  MAX(admission_date) AS most_recent_admission,
  SUM(total_charges_usd) AS lifetime_charges_usd,
  ROUND(AVG(total_charges_usd), 2) AS avg_charge_usd,
  COUNT_IF(readmitted_30d) AS readmission_events,
  COUNT_IF(readmitted_30d) > 0 AS has_readmitted,
  ROUND(AVG(length_of_stay_days), 2) AS avg_los_days,
  ROUND(AVG(satisfaction_score), 2) AS avg_satisfaction,
  COUNT(DISTINCT department) AS departments_visited
FROM workspace.silver.hospital_admissions_clean
GROUP BY patient_id;
