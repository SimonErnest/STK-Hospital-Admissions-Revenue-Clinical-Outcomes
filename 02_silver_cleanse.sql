-- 02_silver_cleanse.sql
-- STK Hospital lakehouse — Silver layer
-- Typing, standardization, validity ranges, and dedupe of the bronze table.
-- Result: workspace.silver.hospital_admissions_clean — 49,807 rows
--   (50,900 - 893 exact duplicates - 200 null/blank PatientID rows)
-- Category reductions: departments 42→12, sex codes 14→3 (M/F/U),
--   insurers 16→8, physicians 114→57, readmitted flags 10 variants→boolean.
-- Date parsing: 7 formats in one column resolved via a coalesce chain
--   (unparsed dates: 18,145 → 0). Ambiguous slash dates parse US month-first
--   (2,796 rows parse only as MM/dd/yyyy; 0 rows parse only as dd/MM/yyyy).
-- 234 discharge-before-admission rows are KEPT and flagged downstream (suspect_date_rows).

CREATE SCHEMA IF NOT EXISTS workspace.silver;

CREATE OR REPLACE TABLE workspace.silver.hospital_admissions_clean AS
WITH typed AS (
  SELECT
    trim(`PatientID`) AS patient_id,
    trim(`Patient Name`) AS patient_name,
    CASE WHEN try_cast(trim(`Age`) AS INT) BETWEEN 0 AND 120
         THEN try_cast(trim(`Age`) AS INT) END AS age,
    CASE lower(trim(`Sex`))
      WHEN 'm' THEN 'M'  WHEN 'male'  THEN 'M'
      WHEN 'f' THEN 'F'  WHEN 'female' THEN 'F'
      WHEN 'n/a' THEN NULL WHEN 'null' THEN NULL WHEN '' THEN NULL
      ELSE 'U'
    END AS sex,
    coalesce(
      try_to_date(`Admission Date`, 'dd MMM yyyy'),
      try_to_date(`Admission Date`, 'MMMM dd, yyyy'),
      try_to_date(`Admission Date`, 'dd-MM-yyyy'),
      try_to_date(`Admission Date`, 'MM/dd/yyyy'),
      try_to_date(`Admission Date`, 'yyyy/MM/dd'),
      try_to_date(left(`Admission Date`, 10), 'yyyy-MM-dd')
    ) AS admission_date,
    coalesce(
      try_to_date(`Discharge Date`, 'dd MMM yyyy'),
      try_to_date(`Discharge Date`, 'MMMM dd, yyyy'),
      try_to_date(`Discharge Date`, 'dd-MM-yyyy'),
      try_to_date(`Discharge Date`, 'MM/dd/yyyy'),
      try_to_date(`Discharge Date`, 'yyyy/MM/dd'),
      try_to_date(left(`Discharge Date`, 10), 'yyyy-MM-dd')
    ) AS discharge_date,
    CASE lower(trim(`Department`))
      WHEN 'cardiology' THEN 'Cardiology'  WHEN 'cardio' THEN 'Cardiology'  WHEN 'cardiolgy' THEN 'Cardiology'
      WHEN 'er' THEN 'Emergency'         WHEN 'emergency' THEN 'Emergency' WHEN 'emergncy' THEN 'Emergency'
      WHEN 'gen surgery' THEN 'General Surgery' WHEN 'general surgery' THEN 'General Surgery'
      WHEN 'i.c.u.' THEN 'ICU'          WHEN 'icu' THEN 'ICU'              WHEN 'intensive care' THEN 'ICU'
      WHEN 'maternity' THEN 'Maternity'
      WHEN 'nerology' THEN 'Neurology'   WHEN 'neuro' THEN 'Neurology'      WHEN 'neurology' THEN 'Neurology'
      WHEN 'oncolgy' THEN 'Oncology'     WHEN 'oncology' THEN 'Oncology'
      WHEN 'obstetrics' THEN 'Obstetrics'
      WHEN 'ortho' THEN 'Orthopedics'    WHEN 'orthopaedics' THEN 'Orthopedics' WHEN 'orthopedics' THEN 'Orthopedics'
      WHEN 'paediatrics' THEN 'Pediatrics' WHEN 'peds' THEN 'Pediatrics'   WHEN 'pediatrics' THEN 'Pediatrics'
      WHEN 'phsychiatry' THEN 'Psychiatry' WHEN 'psych' THEN 'Psychiatry' WHEN 'psychiatry' THEN 'Psychiatry'
      WHEN 'surgery' THEN 'Surgery'
      ELSE NULL
    END AS department,
    nullif(nullif(upper(trim(`Diagnosis Code`)), 'TBD'), '') AS diagnosis_code,
    trim(`Diagnosis Desc`) AS diagnosis_desc,
    initcap(regexp_replace(trim(`Attending Physician`), '^(Dr\\.?\\s+)', '')) AS attending_physician,
    CASE WHEN upper(trim(`Admission Type`)) IN ('NULL', 'N/A', '') THEN NULL
         ELSE trim(`Admission Type`) END AS admission_type,
    CASE WHEN try_cast(trim(`Length of Stay (days)`) AS INT) >= 0
         THEN try_cast(trim(`Length of Stay (days)`) AS INT) END AS length_of_stay_days,
    CASE lower(trim(`Insurance`))
      WHEN 'aetna' THEN 'Aetna'
      WHEN 'bcbs' THEN 'Blue Cross Blue Shield' WHEN 'blue cross' THEN 'Blue Cross Blue Shield' WHEN 'bluecross' THEN 'Blue Cross Blue Shield'
      WHEN 'cigna' THEN 'Cigna'
      WHEN 'medicare' THEN 'Medicare' WHEN 'medicaid' THEN 'Medicaid'
      WHEN 'private' THEN 'Private'
      WHEN 'self-pay' THEN 'Self-Pay' WHEN 'self pay' THEN 'Self-Pay'
      WHEN 'united' THEN 'United Healthcare'
      WHEN 'none' THEN NULL WHEN 'null' THEN NULL WHEN '' THEN NULL
      ELSE NULL
    END AS insurance,
    try_cast(regexp_replace(trim(`Total Charges ($)`), '[$,]', '') AS DECIMAL(12,2)) AS total_charges_usd,
    CASE WHEN try_cast(trim(`Temp (F)`) AS DECIMAL(4,1)) BETWEEN 90 AND 110
         THEN try_cast(trim(`Temp (F)`) AS DECIMAL(4,1)) END AS temp_f,
    `Heart Rate` AS heart_rate,
    `BP Systolic` AS bp_systolic,
    try_cast(trim(`BP Diastolic`) AS INT) AS bp_diastolic,
    try_cast(trim(`Weight (kg)`) AS DECIMAL(5,1)) AS weight_kg,
    CASE lower(trim(`Readmitted 30d`))
      WHEN '1' THEN true  WHEN 'y' THEN true  WHEN 'yes' THEN true  WHEN 'true' THEN true
      WHEN '0' THEN false WHEN 'n' THEN false WHEN 'no' THEN false WHEN 'false' THEN false
      ELSE NULL
    END AS readmitted_30d,
    CASE WHEN upper(trim(`Discharge Disposition`)) IN ('NULL', 'N/A', '') THEN NULL
         ELSE trim(`Discharge Disposition`) END AS discharge_disposition,
    CASE WHEN try_cast(trim(`Satisfaction (1-5)`) AS INT) BETWEEN 1 AND 5
         THEN try_cast(trim(`Satisfaction (1-5)`) AS INT) END AS satisfaction_score,
    trim(`Notes`) AS notes,
    _source_file,
    _ingested_at
  FROM workspace.bronze.raw_messy_excel
),
deduped AS (
  SELECT *,
    ROW_NUMBER() OVER (
      PARTITION BY patient_id, patient_name, age, sex, admission_date, discharge_date, department,
        diagnosis_code, diagnosis_desc, attending_physician, admission_type, length_of_stay_days,
        insurance, total_charges_usd
      ORDER BY _ingested_at DESC
    ) AS rn
  FROM typed
  WHERE patient_id IS NOT NULL AND patient_id != ''
)
SELECT
  patient_id, patient_name, age, sex, admission_date, discharge_date, department,
  diagnosis_code, diagnosis_desc, attending_physician, admission_type, length_of_stay_days,
  insurance, total_charges_usd, temp_f, heart_rate, bp_systolic, bp_diastolic, weight_kg,
  readmitted_30d, discharge_disposition, satisfaction_score, notes,
  _source_file, _ingested_at
FROM deduped
WHERE rn = 1;
