# STK Hospital — Admissions & Clinical Outcomes Lakehouse

An end-to-end **Databricks SQL Medallion Architecture** data engineering and analytics project modeled for **STK Hospital**. The pipeline ingests, transforms, and governs **46 months (Jan 2022 – Oct 2025)** of patient admissions, clinical diagnoses and outcomes, and billing charges into an **AI/BI Executive Dashboard** and a natural-language **Databricks Genie Space**.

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

## Business Scope & Data Model

* **46-Month Longitudinal Coverage:** 49,807 clean admission records (from 50,900 raw rows) spanning `2022-01` through `2025-10`, covering demographics, diagnoses, vitals, billing, and clinical outcomes.
* **12 Departments & 57 Physicians:** Clinical operations standardized from a deliberately messy source — 42 department spellings → 12, 114 physician name variants → 57, 16 insurer aliases → 8 payers, and 13 ICD-10 diagnosis codes.
* **Clinical Outcomes Tracking:** Tracks `readmitted_30d` flags and discharge dispositions to surface a **19.66%** 30-day readmission rate, a **2.85%** mortality rate, and a **5.01-day** average length of stay across **38,303 unique patients**.
* **Billing & Charges:** Governs `total_charges_usd` to the cent — **$8,480,463,466.99** across all encounters at a **$174,610.10** average per admission, reconciled exactly across silver, gold, and the semantic layer.

## Repository Structure

| File | Layer | Description |
| :--- | :--- | :--- |
| `01_bronze_ingest.sql` | **Bronze** | Lands the raw Excel from a Unity Catalog Volume with `read_files(format => 'excel')`; Delta column mapping keeps headers containing spaces, `$`, and parentheses as legal column names; appends `_source_file` / `_ingested_at` lineage metadata. 50,900 raw rows. |
| `02_silver_cleanse.sql` | **Silver** | Types and standardizes every column: 42 department spellings → 12, 14 sex codes → 3, 16 insurer aliases → 8, 114 physician variants → 57, 10 readmission variants → boolean, currency strings → `DECIMAL(12,2)`, and 7 date formats parsed with a `coalesce(try_to_date)` chain (18,145 unparsed dates → 0). Removes 893 exact duplicates and 200 null-PatientID rows → 49,807 clean encounters. |
| `03_gold_marts.sql` | **Gold** | Builds six purpose-built marts: monthly department trends (552 rows), department scorecard (12), physician scorecard (684), diagnosis analysis (13), payer monthly mix (368), and patient value cohorts (38,303) — all reconciling exactly to silver revenue. |
| `04_semantic_metric_view.sql` | **Semantic / BI** | Defines the governed Unity Catalog Metric View `hospital_kpi_metrics` (11 dimensions, 10 formatted measures) powering the AI/BI Dashboard and Genie space. |
| `05_dashboard_STK_Hospital_Admissions_Revenue.lvdash.json` | **BI** | The complete 14-widget executive dashboard definition — import via the Databricks dashboard UI or Declarative Automation Bundles. |
| `assets/` | Media | Dashboard and Genie screenshots. |
| `README.md` | Docs | This file. |

---

## AI/BI Dashboard & Databricks Genie

### Executive AI/BI Dashboard
* **KPI Counters:** Total Admissions (49,807), Unique Patients (38,303), Total Charges ($8.5B), 30-Day Readmission Rate (19.66%), Mortality Rate (2.85%), Avg Length of Stay (5.01 days), Avg Patient Satisfaction (3.76/5), and Avg Charge per Admission ($174.6K).
* **46-Month Admissions Trend:** Monthly admissions segmented across all 12 departments from `2022-01` through `2025-10`.
* **Payer Mix & Age-Band Breakdowns:** Revenue across 8 insurance payers — including ~$797M of honestly-surfaced unknown-payer charges — and admissions by age band.
* **Department Outcomes Scatter & Scorecard:** Avg Charge vs. Avg Length of Stay colored by department and sized by revenue, plus a ranked scorecard where Emergency leads at **$1,573,743,037.46** across 9,963 admissions (20.12% readmission, 2.79% mortality).

![STK Hospital AI/BI Dashboard](assets/dashboard_executive_overview.png)

### Self-Service Analytics with Databricks Genie
Connected to `hospital_kpi_metrics` and all six gold marts to answer natural-language questions such as:
* *"What is the total charges vs. average length of stay by department across all 46 months?"*
* *"Which department has the highest 30-day readmission rate, and which payers does it bill?"*
* *"List the top 10 diagnoses by total charges and average length of stay."*

![STK Hospital Genie Space](assets/stk_hospital_genie.png)

