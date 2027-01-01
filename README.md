🏥 STK Hospital — Admissions, Revenue & Clinical Outcomes
An end-to-end Databricks SQL Medallion Architecture project modeling 46 months (Jan 2022 – Oct 2025) of hospital admissions for a single facility with 38,303 unique patients and $8.48B in total charges. Designed specifically to showcase large-scale messy-Excel data cleansing, Unity Catalog Metric Views, 4-dimensional scatter plot matrices, a published executive AI/BI Dashboard, and self-service Databricks Genie analytics.

⚠️ Synthetic showcase dataset (50,900 raw rows). Built for portfolio demonstration, not real clinical use.

# Hospital Admissions & Clinical Economics Lakehouse Pipeline

An end-to-end **Databricks Medallion Architecture** data engineering and analytics project that ingests a raw, messy hospital admissions Excel workbook (**50,900 rows across 26 string columns**) into Unity Catalog, cleanses and deduplicates it into a typed Silver layer (**49,807 verified records**), builds **6 Gold clinical and financial marts**, and powers an **AI/BI Executive Dashboard** and **Databricks Genie Space**.

---

## Business Scope & Data Quality Transformation

* **Raw Excel Ingestion (`50,900 rows · 26 columns`):** Captures raw spreadsheet records into `workspace.bronze.raw_messy_excel` with all fields preserved as `STRING` to prevent ingestion failures from malformed dates, currency symbols, whitespace, or inconsistent casing.
* **Silver Cleansing & Deduplication (`49,807 clean rows`):** Standardizes clinical categories, parses mixed date formats, resolves nulls and negative billing anomalies, and removes **1,093 duplicate records** using window-function deduplication (`ROW_NUMBER()`).
* **6 Curated Gold Analytics Marts:** Aggregates hospital performance across monthly department trends, department scorecards, physician productivity, diagnosis economics, payer mix shifts, and patient value cohorts.
* **Governed Semantic Layer & AI:** Centralizes KPI definitions in a **Unity Catalog Metric View** (`hospital_kpi_metrics`) connected to both an **AI/BI Dashboard** and a self-service **Databricks Genie Space**.

---

## Architecture Diagram

```mermaid
flowchart LR
    subgraph Source ["0. Landing Zone"]
        direction TB
        XLS[("Messy Hospital Excel<br/>(.xlsx in UC Volume)")]
    end

    subgraph Bronze ["1. Bronze Layer (workspace.bronze)"]
        direction TB
        B1[("raw_messy_excel<br/>50,900 rows · 26 string cols")]
    end

    subgraph Silver ["2. Silver Layer (workspace.silver)"]
        direction TB
        S1[("hospital_admissions_clean<br/>49,807 rows · typed & deduped")]
    end

    subgraph Gold ["3. Gold Layer (workspace.gold)"]
        direction TB
        G1[("gold_monthly_dept_trends")]
        G2[("gold_department_scorecard")]
        G3[("gold_physician_scorecard")]
        G4[("gold_diagnosis_analysis")]
        G5[("gold_payer_monthly_mix")]
        G6[("gold_patient_value_cohorts")]
    end

    subgraph Semantic ["4. Semantic & Consumption Layer"]
        direction TB
        M1{{"hospital_kpi_metrics<br/>(Unity Catalog Metric View)"}}
        C1["AI/BI Dashboard<br/>(KPIs, Trend, Scatter)"]
        C2["Databricks Genie Space"]
        M1 --> C1
        M1 --> C2
    end

    XLS --> B1
    B1 --> S1

    S1 --> G1
    S1 --> G2
    S1 --> G3
    S1 --> G4
    S1 --> G5
    S1 --> G6

    S1 --> M1
    G1 --> C1
    G2 --> C1
    Gold --> C2
```

---

## Repository Structure

| File | Layer | Description |
| :--- | :--- | :--- |
| `01_bronze_excel_ingestion.sql` | **Bronze** | Ingests the raw 50,900-row, 26-column Excel file from a Unity Catalog Volume into `workspace.bronze.raw_messy_excel` with lineage metadata. |
| `02_silver_hospital_cleaning.sql` | **Silver** | Cleanses text casing, standardizes dates and numeric billing fields, and deduplicates records down to 49,807 clean rows in `hospital_admissions_clean`. |
| `03_gold_hospital_marts.sql` | **Gold** | Builds 6 aggregated analytical tables covering departments, physicians, diagnoses, monthly payer mix, and patient value cohorts. |
| `04_hospital_semantic_metrics.sql` | **Semantic / BI** | Defines the governed Unity Catalog Metric View (`hospital_kpi_metrics`) powering the AI/BI Dashboard and Databricks Genie space. |

---

## AI/BI Dashboard & Databricks Genie

### Executive AI/BI Dashboard
* **Hospital KPI Counters:** Total Admissions (`49,807`), Total Billed Charges, Net Collections, Average Length of Stay (LOS), and Readmission/Outcome Rates.
* **Monthly Department & Payer Trends:** Tracks admission volume and payer mix shifts (`gold_monthly_dept_trends` & `gold_payer_monthly_mix`).
* **Department & Physician Scatter Analysis:** Evaluates clinical efficiency and revenue performance across departments and attending physicians.

![Hospital Admissions AI/BI Dashboard](assets/hospital_dashboard.png)

### Self-Service Analytics with Databricks Genie
Connected to `hospital_kpi_metrics` and all 6 Gold marts to answer natural-language clinical and operational questions such as:
* *"Which hospital departments have the highest total admissions and average billing per patient?"*
* *"Compare monthly admission trends and payer mix across our top 5 diagnosis categories."*
* *"Which physicians lead in patient volume and clinical efficiency?"*

![Hospital Admissions Genie Space](assets/hospital_genie.png)

Revenue reconciles to the cent ($8,480,463,466.99) across silver, gold, and the semantic layer.

🏥 Business Scope & Clinical Coverage
49,807 Clean Encounters: 46 months of granular admission records (2022–2025) cleansed from 50,900 raw rows (893 exact duplicates and 200 null-PatientID rows removed), spanning demographics, admissions, diagnoses, vitals, billing, and clinical outcomes.
12 Departments & 57 Physicians: CASE-standardized from 42 department spellings and 114 physician name variants; 14 sex codes → 3; 16 insurer aliases → 8 payers; 13 ICD-10 diagnosis codes.
Purpose-Built Marts: Dedicated gold tables engineered for the monthly admissions trend, department scorecard, physician performance, diagnosis outcomes, payer mix, and patient lifetime-value cohorts (38,303 patients with age bands).
$8,480,463,466.99 in Total Charges: reconciled to the cent across silver, gold, and the semantic layer.
1️⃣ Bronze — Ingestion (01_bronze_ingest.sql)
Lands the raw Excel with read_files(format => 'excel') straight from a Unity Catalog Volume
Delta column mapping (delta.columnMapping.mode = 'name') so headers full of spaces, $, and parentheses survive as legal column names
Appends lineage metadata (_source_file, _ingested_at)
50,900 rows, 26 columns, everything as strings — no cleaning, no judgment
2️⃣ Silver — Cleansing (02_silver_cleanse.sql)
The layer where the real work happened:

Mess	Fix	Result
Department spellings	CASE-standardized (cardio, cardiolgy, emergncy, nerology…)	42 → 12
Sex codes	M / male / f / female / nulls → canonical	14 → 3 (M/F/U)
Attending physicians	Stripped "Dr.", initcap	114 → 57
Insurers	Alias mapping	16 → 8
Readmitted 30d	10 truthy/falsy variants → boolean	10 → TRUE/FALSE
Charges	regexp_replace('[$,]','') → DECIMAL(12,2)	"$12,415.87" → numeric
Dates	7 formats in one column, parsed with a coalesce chain	18,145 unparsed → 0
Invalid vitals	try_cast + plausibility ranges (age 0–120, temp 90–110°F, satisfaction 1–5)	nulled, rows kept
Sentinels	'NULL' / 'N/A' / 'TBD' / '' → real NULLs	
Duplicates	ROW_NUMBER() over the full row shape	893 removed
Notable detail: the ambiguous MM/dd/yyyy vs dd/MM/yyyy question was settled with evidence — only 2,796 rows parsed exclusively as month-first, zero as day-first, so US-style parsing was applied. 234 discharge-before-admission rows were kept and flagged downstream rather than silently deleted.

3️⃣ Gold — Analytics Marts (03_gold_marts.sql)
Six marts, all reconciled exactly to silver revenue ($8,480,463,466.99):

Mart	Rows	Purpose
gold_monthly_dept_trends	552 (46 months × 12 depts)	time-series charts
gold_department_scorecard	12	department ranking by revenue, LOS, outcomes
gold_physician_scorecard	684	physician performance
gold_diagnosis_analysis	13	ICD-code level outcomes
gold_payer_monthly_mix	368	payer revenue mix over time
gold_patient_value_cohorts	38,303	patient lifetime value with age bands
4️⃣ Semantic + AI (04_semantic_metric_view.sql)
Unity Catalog metric view workspace.gold.hospital_kpi_metrics — 11 dimensions (Admission Month, Quarter, Department, Age Band, Insurance, …) and 10 governed measures (Total Admissions, Total Charges USD, Readmission Rate, Mortality Rate, Avg LOS, Avg Satisfaction, …), with display formatting (compact USD currency, percentages) baked in. One definition of every KPI, reused by the dashboard, ad-hoc SQL, and Genie — so "readmission rate" means the same thing everywhere.

Published AI/BI dashboard — 14 widgets, all measure-backed. Genie space — conversational analytics wired into the dashboard's Ask Genie button. Both detailed in the AI/BI Dashboard & Databricks Genie section below.

📁 Repository Structure
File	Layer	Description
01_bronze_ingest.sql	Bronze	Lands the raw Excel from a Unity Catalog Volume with read_files(format => 'excel'); Delta column mapping keeps headers containing spaces, $, and parentheses as legal column names; appends _source_file / _ingested_at lineage metadata. 50,900 raw rows.
02_silver_cleanse.sql	Silver	Types and standardizes every column: 42 department spellings → 12, 14 sex codes → 3, 16 insurer aliases → 8, 114 physician variants → 57, 10 readmission variants → boolean, currency strings → DECIMAL(12,2), and 7 date formats parsed with a coalesce(try_to_date) chain (18,145 unparsed dates → 0). Removes 893 exact duplicates and 200 null-PatientID rows → 49,807 clean encounters.
03_gold_marts.sql	Gold	Builds six purpose-built marts: monthly department trends (552 rows), department scorecard (12), physician scorecard (684), diagnosis analysis (13), payer monthly mix (368), and patient value cohorts (38,303) — all reconciling exactly to silver revenue.
04_semantic_metric_view.sql	Semantic / BI	Defines the governed Unity Catalog Metric View hospital_kpi_metrics (11 dimensions, 10 formatted measures) powering the AI/BI Dashboard and Genie space.
05_dashboard_STK_Hospital_Admissions_Revenue.lvdash.json	BI	The complete 14-widget executive dashboard definition — import via the Databricks dashboard UI or Declarative Automation Bundles.
assets/	Media	Dashboard and Genie screenshots.
README.md	Docs	This file.
🖥️ AI/BI Dashboard & Databricks Genie
AI/BI Dashboard Highlights
8 Governed KPI Counters: 49,807 admissions · 38,303 unique patients · $8.5B total charges · 19.66% 30-day readmission rate · 2.85% mortality rate · 5.01-day avg length of stay · 3.76/5 patient satisfaction · $174.6K avg charge per admission.
Monthly Admissions Trend by Department: 46 months × 12 departments, measure-backed by the metric view.
Payer Mix & Age-Band Admissions: revenue by insurance — including an honestly-surfaced ~$797M unknown-payer bar from messy source nulls — and admissions by age band.
4D Department Outcomes Scatter: Avg Charge vs. Avg Length of Stay, colored by department and sized by total revenue.
Department Performance Scorecard: ranked by revenue — Emergency leads at $1.57B across 9,963 admissions (20.12% readmission, 2.79% mortality); Obstetrics is smallest at $2.9M.
STK Hospital AI/BI Dashboard

Self-Service Analytics with Databricks Genie
Connected to hospital_kpi_metrics and all six gold marts to answer natural-language questions such as:

"Which departments generate the highest revenue per admission, and how do their readmission rates compare?"
"Compare total charges and average patient satisfaction across Medicare, Medicaid, and Self-Pay admissions."
"How does average length of stay vary by age band and diagnosis code?"
STK Hospital Genie Space

🚀 Run It Yourself
Prerequisites: a Databricks workspace with Unity Catalog, a SQL warehouse (serverless works), and the source Excel loaded into a Volume. Adjust the Volume path and catalog/schema names to your environment.

# 1. Upload the Excel file to a Unity Catalog Volume, then run in order:
#    01_bronze_ingest.sql        (bronze: raw landing)
#    02_silver_cleanse.sql       (silver: cleanse + dedupe)
#    03_gold_marts.sql           (gold: 6 marts)
#    04_semantic_metric_view.sql (semantic: governed metric view)
Then build the dashboard from 05_dashboard_STK_Hospital_Admissions_Revenue.lvdash.json (import via the Databricks dashboard UI or DABs) and configure a Genie space over the metric view and gold marts.

🧰 Stack
Databricks SQL · Unity Catalog · Delta Lake · Auto Loader / read_files · Medallion Architecture · UC Metric Views · AI/BI Dashboards · Genie

✅ Results Verification
Every layer reconciles — silver SUM(total_charges_usd), all six gold marts, and the metric view grand total all agree on $8,480,463,466.99, and department-level metric-view rows match the gold scorecard exactly. Grand totals: 49,807 admissions · 38,303 unique patients · 19.66% readmission · 2.85% mortality · 5.01-day avg LOS.

Built as a portfolio showcase of end-to-end analytics engineering on Databricks. Questions welcome!
