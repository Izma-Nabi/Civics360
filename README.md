# NYC 311 Civic Operations Data Warehouse & BI Dashboard

End-to-end data warehouse project (DL3004 DWBI): an **ELT pipeline** in PostgreSQL, a **star schema** with surrogate keys, **data quality validation**, **OLAP / analytical SQL**, **index optimization**, and a **Power BI dashboard**.

**Tech stack:** PostgreSQL · SQL · Python (psycopg2, reportlab) · Power BI

---

## Dashboard

### Page 1 - Executive Overview
KPIs (total requests, closure rate, avg resolution, distinct ZIPs) and the monthly trend.

![Executive Overview]<img width="1108" height="661" alt="WhatsApp Image 2026-11-25 at 12 21 27 PM" src="https://github.com/user-attachments/assets/e598923f-4635-4a38-b0b2-0922ab817e9d" />


### Page 2 - Detailed Analysis
Complaint types, borough/ZIP analysis and location segmentation.

![Detailed Analysis]<img width="1171" height="661" alt="WhatsApp Image 2026-11-25 at 12 21 27 PM (1)" src="https://github.com/user-attachments/assets/497b922b-9584-474c-8d5e-14b2fad899fa" />


### Page 3 - Decision Page
Recommended management decisions backed by the dashboard.

![Decision Page]<img width="1198" height="666" alt="WhatsApp Image 2026-11-25 at 12 21 27 PM (2)" src="https://github.com/user-attachments/assets/d8a80388-01fe-4ef2-850e-2d43766639ee" />

---

## Architecture

```
CSV files -> project_staging -> project_dw -> project_reporting -> Power BI
             (raw + cleaned)    (star schema)  (views)
```

| Layer | Schema | Purpose |
|---|---|---|
| Bronze (raw) | `project_staging.raw_*` | Source data loaded unchanged, all columns as TEXT |
| Silver (clean) | `project_staging.stg_*` | Deduplicated, NULLs handled, text standardized, types converted, dates validated |
| Gold (model) | `project_dw` | Star schema: `fact_service_request` + 6 dimensions, surrogate keys from 1001 |
| Gold (reports) | `project_reporting` | Views used by Power BI, plus data quality results |

Pattern: **ELT** - raw data is loaded first, then transformed inside PostgreSQL with SQL.

## Data sources

| File | Content | Rows |
|---|---|---|
| `NYC311data.csv` | NYC 311 service requests (agency NYPD) | 300,698 |
| `fhrw-4uyv.csv` | Housing complaints (labelled HPD, inferred from complaint types) | 5,846,787 |
| `BK/BX/MN/QN/SI_18v1.csv` | NYC PLUTO property data (used to enrich ZIP codes) | 859,212 |

Warehouse fact table: **6,147,485** service requests.

## Star schema

- **Fact:** `fact_service_request` (one row per service request; measures: `resolution_hours`, `is_closed`, `request_count`)
- **Dimensions:** `dim_date`, `dim_agency`, `dim_complaint_type`, `dim_location` (enriched with PLUTO), `dim_status`, `dim_channel`

Mapping to the assignment wording: orders = service requests, customers = ZIP codes, products = complaint types, revenue = request volume.

## Repository structure

```
.
|-- load.py                          # loads CSVs into raw TEXT tables (run once)
|-- sql/
|   |-- 01_schemas.sql               # creates project_staging / project_dw / project_reporting
|   |-- 01b_raw_tables.sql           # copies raw tables into project_staging
|   |-- 02_staging.sql               # cleaning: dedupe, NULLs, text, types, validation
|   |-- 03_dw_schema.sql             # dimensions + fact (surrogate keys)
|   |-- 04_load_dimensions.sql       # dimension loads
|   |-- 05_load_fact.sql             # fact load (business key -> surrogate key)
|   |-- 06_reporting.sql             # reporting views
|   |-- 07_data_quality.sql          # completeness / accuracy / integrity checks
|   |-- 08_verify.sql                # verification of all layers
|   |-- 09_analytical_queries.sql    # aggregations + window functions
|   |-- 10_olap_queries.sql          # ROLLUP, CUBE, GROUPING SETS
|   |-- 11_reporting_views_phase3.sql# views for Power BI
|   |-- 12_indexes_before.sql        # baseline (drop indexes)
|   |-- 13_indexes_after.sql         # CREATE INDEX
|   |-- 14_perf_queries.sql          # EXPLAIN ANALYZE queries
|   |-- 15_verify_phase3.sql         # Phase 3 verification
|   `-- fixes/
|       |-- fix_closed_dates.sql     # date repair + closure_status
|       |-- fix_agency_hpd.sql       # agency label for the housing file
|       `-- fix_hpd_closure.sql      # closed/open status from resolution text
|-- run_all.ps1 / run_phase3.ps1     # run the SQL pipeline from PowerShell
|-- make_reports.py                  # Data Cleaning + Data Quality PDFs
|-- make_phase3_reports.py           # Indexing + Business Insights PDFs
|-- make_screenshots_pdf.py          # dashboard screenshots -> PDF
|-- POWERBI_GUIDE.md                 # how the dashboard was built
`-- docs/
    |-- screenshots/                 # dashboard images used above
    `-- reports/                     # generated PDF reports
```

## How to run

Prerequisites: PostgreSQL, Python 3, Power BI Desktop.

```bash
pip install psycopg2-binary reportlab
```

1. Put the CSV files in `D:\data` and create the database `nyc311`.
2. Load raw data: `py load.py`
3. Phase 2 pipeline: `.\run_all.ps1` (or run `sql/01` ... `sql/07` in order)
4. Data repairs (run once, in this order): `sql/fixes/fix_closed_dates.sql`, `fix_agency_hpd.sql`, `fix_hpd_closure.sql`
5. Phase 3: `.\run_phase3.ps1`
6. Reports: `py make_reports.py` and `py make_phase3_reports.py`
7. Open Power BI and connect to PostgreSQL (`localhost`, database `nyc311`); see `POWERBI_GUIDE.md`


| Metric | Value |
|---|---|
| Fact rows | 6,147,485 |
| NYPD closure rate (tracked requests) | ~86% |
| Average resolution time (NYPD, closed requests) | ~68 hours (median ~2.5 hours) |
| Data quality checks passed | _fill in from Data_Quality_Report.pdf_ |
| Query speed-up with indexes | _fill in from Indexing_Report.pdf_ |

## Data quality notes and limitations

- The housing file has **no closed date**, so HPD has a closed/open status (derived from `resolution_description`) but **no resolution time**. Resolution analysis covers NYPD rows only.
- The HPD agency label is **inferred** from complaint types (heat, plumbing, paint/plaster, etc.) because the file has no agency column.
- Known data-quality findings: some rows have an unknown borough and `dim_complaint_type` holds fewer than 100 members.
- Dates before 2010 or in the future are removed; closed dates that are invalid or more than 5 years after creation are set to NULL.


