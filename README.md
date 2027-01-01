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
* **Billing & Charges:** Governs `total_charges_usd` to the cent — **$356,325,810.99** in cleaned revenue across all encounters (average **$7,359** per admission, median **$4,878**), reconciled exactly across silver, gold, and the semantic layer.
* **Outlier Flagging:** 155 raw bills ≥ $1M (max **$98.85M**) arrive in the bronze source and carry 95.8% of the raw $8.48B total. They are flagged (`is_outlier_charge`) in silver and excluded from every revenue aggregate in gold and the metric view; clinical KPIs are charge-independent and unaffected.

## Repository Structure

| File | Layer | Description |
| :--- | :--- | :--- |
| `01_bronze_ingest.sql` | **Bronze** | Lands the raw Excel from a Unity Catalog Volume with `read_files(format => 'excel')`; Delta column mapping keeps headers containing spaces, `$`, and parentheses as legal column names; appends `_source_file` / `_ingested_at` lineage metadata. 50,900 raw rows. |
| `02_silver_cleanse.sql` | **Silver** | Types and standardizes every column: 42 department spellings → 12, 14 sex codes → 3, 16 insurer aliases → 8, 114 physician variants → 57, 10 readmission variants → boolean, currency strings → `DECIMAL(12,2)`, and 7 date formats parsed with a `coalesce(try_to_date)` chain (18,145 unparsed dates → 0). Removes 893 exact duplicates and 200 null-PatientID rows → 49,807 clean encounters. |
| `03_gold_marts.sql` | **Gold** | Builds six purpose-built marts: monthly department trends (552 rows), department scorecard (12), physician scorecard (684), diagnosis analysis (13), payer monthly mix (368), and patient value cohorts (38,303) — revenue aggregates exclude flagged outlier mega-bills and reconcile to the cleaned $356,325,810.99. |
| `04_semantic_metric_view.sql` | **Semantic / BI** | Defines the governed Unity Catalog Metric View `hospital_kpi_metrics` (11 dimensions, 10 formatted measures) powering the AI/BI Dashboard and Genie space. |
| `05_dashboard_STK_Hospital_Admissions_Revenue.lvdash.json` | **BI** | The complete 14-widget executive dashboard definition — import via the Databricks dashboard UI or Declarative Automation Bundles. |
| `assets/` | Media | Dashboard and Genie screenshots. |
| `README.md` | Docs | This file. |

---

## AI/BI Dashboard & Databricks Genie

### Executive AI/BI Dashboard
* **KPI Counters:** Total Admissions (49,807), Unique Patients (38,303), Total Charges ($356.3M), 30-Day Readmission Rate (19.66%), Mortality Rate (2.85%), Avg Length of Stay (5.01 days), Avg Patient Satisfaction (3.76/5), and Avg Charge per Admission ($7,359 — outlier mega-bills are flagged and excluded; median charge is $4.9K).
* **46-Month Admissions Trend:** Monthly admissions segmented across all 12 departments from `2022-01` through `2025-10`.
* **Payer Mix & Age-Band Breakdowns:** Revenue across 8 insurance payers — including an honestly-surfaced $29.3M unknown-payer bar (3,854 admissions) from messy source nulls — and admissions by age band.
* **Department Outcomes Scatter & Scorecard:** Avg Charge vs. Avg Length of Stay colored by department and sized by revenue, plus a ranked scorecard where Emergency leads at **$69.9M** across 9,963 admissions (20.12% readmission, 2.79% mortality); the raw source's $1.57B Emergency figure was outlier-driven and is now excluded.

<img width="1409" height="738" alt="P071" src="https://github.com/user-attachments/assets/37c555c5-0885-4198-b42b-dedf8b6d4a7c" />
<img width="1434" height="489" alt="P072" src="https://github.com/user-attachments/assets/fc5e3be8-bd08-4706-951c-5261e157a3db" />
<img width="1413" height="389" alt="P073" src="https://github.com/user-attachments/assets/85bfec91-5fc4-4337-8469-c1927341eddb" />
<img width="1413" height="401" alt="P074" src="https://github.com/user-attachments/assets/04764e35-9501-4764-a3a4-9f0745b8d704" />
<img width="1434" height="449" alt="P075" src="https://github.com/user-attachments/assets/9c15b547-af45-4582-bd79-bccd382602db" />


### Self-Service Analytics with Databricks Genie
Connected to `hospital_kpi_metrics` and all six gold marts to answer natural-language questions such as:
* *"What is the total charges vs. average length of stay by department across all 46 months?"*
* *"Which department has the highest 30-day readmission rate, and which payers does it bill?"*
* *"List the top 10 diagnoses by total charges and average length of stay."*

<img width="679" height="797" alt="GP071" src="https://github.com/user-attachments/assets/0432f9a3-9a2c-4a70-b183-0b28eca27245" />
<img width="636" height="826" alt="GP072" src="https://github.com/user-attachments/assets/acba8745-54eb-4f6b-9986-262f30d67168" />
<img width="782" height="774" alt="GP073" src="https://github.com/user-attachments/assets/089a7f7a-08c1-4ed2-adfd-0617b2619fcb" />
<img width="908" height="628" alt="GP074" src="https://github.com/user-attachments/assets/6f1c8881-51cc-411f-b3cd-569be2f6f2aa" />


