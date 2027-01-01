-- 04_semantic_metric_view.sql
-- STK Hospital lakehouse — Semantic layer
-- Unity Catalog metric view: 11 dimensions, 10 governed measures.
-- One definition of every KPI for dashboards, ad-hoc SQL, and Genie.
-- Verified: grand totals 49,807 admissions / 38,303 patients / $8,480,463,466.99,
-- department rows match gold_department_scorecard exactly.

CREATE OR REPLACE VIEW workspace.gold.hospital_kpi_metrics
WITH METRICS
LANGUAGE YAML
AS $$
  version: 1.1
  source: workspace.silver.hospital_admissions_clean
  comment: Governed hospital admissions KPIs for executive dashboards and Genie Q&A
  dimensions:
    - name: Admission Month
      expr: date_trunc('MONTH', admission_date)
      format:
        type: date
        date_format: locale_short_month
    - name: Calendar Year
      expr: year(admission_date)
    - name: Quarter
      expr: concat('Q', quarter(admission_date), ' ', year(admission_date))
    - name: Department
      expr: department
    - name: Admission Type
      expr: admission_type
    - name: Insurance
      expr: insurance
    - name: Sex
      expr: sex
    - name: Age Band
      expr: |-
        CASE WHEN age IS NULL THEN 'Unknown'
             WHEN age < 18 THEN '0-17'
             WHEN age < 35 THEN '18-34'
             WHEN age < 50 THEN '35-49'
             WHEN age < 65 THEN '50-64'
             WHEN age < 75 THEN '65-74'
             ELSE '75+' END
    - name: Diagnosis Code
      expr: diagnosis_code
    - name: Attending Physician
      expr: attending_physician
    - name: Discharge Disposition
      expr: discharge_disposition
  measures:
    - name: Total Admissions
      expr: COUNT(*)
    - name: Unique Patients
      expr: COUNT(DISTINCT patient_id)
    - name: Total Charges
      expr: SUM(total_charges_usd)
      format:
        type: currency
        currency_code: USD
        abbreviation: compact
    - name: Avg Charge
      expr: AVG(total_charges_usd)
      format:
        type: currency
        currency_code: USD
    - name: Avg Length of Stay (Days)
      expr: AVG(length_of_stay_days)
      format:
        type: number
        decimal_places:
          type: exact
          places: 2
    - name: Readmission Rate
      expr: AVG(CASE WHEN readmitted_30d IS TRUE THEN 1.0 WHEN readmitted_30d IS FALSE THEN 0.0 END)
      format:
        type: percentage
        decimal_places:
          type: exact
          places: 2
    - name: Readmitted Admissions
      expr: COUNT_IF(readmitted_30d)
    - name: Mortality Rate
      expr: AVG(CASE WHEN discharge_disposition = 'Deceased' THEN 1.0 ELSE 0.0 END)
      format:
        type: percentage
        decimal_places:
          type: exact
          places: 2
    - name: Deceased Patients
      expr: COUNT_IF(discharge_disposition = 'Deceased')
    - name: Avg Satisfaction
      expr: AVG(satisfaction_score)
      format:
        type: number
        decimal_places:
          type: exact
          places: 2
$$;
