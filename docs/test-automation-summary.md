# dbt View Test Automation — Technical Summary

> **Platform**: Azure Databricks (Unity Catalog) · **dbt Core 1.10 / databricks-adapter 1.11** · **Target**: `adb_cp_dev1`
> **Scope**: CP (Corporate Profile) zone views — R3 release · **Author**: Brindha Gopu

---

## 1. What This Automates

A single command validates all CP zone Databricks views end-to-end and delivers an HTML email report:

```bash
./run-tests.sh adb_cp_dev1
```

**That one command does:**
1. Runs the full dbt test suite against the `adb_cp_dev1` Databricks target
2. Parses the dbt log for PASS / FAIL / ERROR / WARN counts
3. For each failure, classifies the error type and adds a fix suggestion
4. For count-check failures, connects to Databricks and fetches the actual `Expected: X, Got: Y` figures
5. Assembles an HTML report (`report.html`) from a template
6. Emails the report directly via Microsoft Outlook

---

## 2. Views Under Test

| # | View | Domain | Schema (Unity Catalog) |
|---|------|--------|----------------------|
| 1 | `intelcorporate_supplier_business_organization_name` | Supplier | `cp_master_data.supplier_cp` |
| 2 | `intelcorporate_supplier_certification_detail` | Supplier | `cp_master_data.supplier_cp` |
| 3 | `intelcorporate_direct_customer_profile` | Customer | `cp_master_data.customer_cp` |
| 4 | `intelcorporate_direct_customer_detail` | Customer | `cp_master_data.customer_cp` |
| 5 | `intelcorporate_shipping_point_detail` | Location | `cp_master_data.location_cp` |
| 6 | `intelcorporate_storage_location` | Location | `cp_master_data.location_cp` |

---

## 3. Test Cases Covered

### 3.1 Column Completeness
**Test**: `dbt_expectations.expect_columns_to_exist`  
**What it checks**: Every column declared in `schema.yml` must be present in the live Databricks view.  
**How it catches issues**: If the view was deployed with a different column list than the mapping spec, this test fails immediately.  
**Report label**: *"Confirm the Column list as per the mapping"*

### 3.2 NOT NULL / Mandatory Field Checks
**Test**: dbt built-in `not_null`  
**What it checks**: Key business columns (e.g. `supplier_id`, `certification_dt`, `plant_cd`, `create_agent_id`) must never be null.  
**Applied on**: ~5–8 critical columns per view, covering PKs, effective dates, and audit fields.  
**Report label**: *"NULL value check — column: `<col_name>`"*

### 3.3 Uniqueness Checks
**Test**: dbt built-in `unique`  
**What it checks**: Columns declared as unique keys must contain no duplicate values.  
**Applied on**: Primary identifier columns where business rules require uniqueness.  
**Report label**: *"uniqueness check — column: `<col_name>`"*

### 3.4 Referential Integrity
**Test**: dbt built-in `relationships`  
**What it checks**: FK-style relationships between views — values in one column must exist in a reference dataset.  
**Report label**: *"referential integrity check"*

### 3.5 Source-to-Target Row Count Check *(Custom)*
**Test**: custom macro `test_source_count_matches`  
**What it checks**: The CP view's row count must equal the row count of its upstream source.  
**Two modes supported**:

| Mode | Used for |
|------|----------|
| Single source `source_schema` + `source_table` | Direct pass-through views (no filtering/dedup) |
| Custom `source_count_sql` (raw SQL expression) | Multi-source UNION ALL views with complex logic |

**Per-view source mapping**:

| View | Source |
|------|--------|
| `supplier_business_organization_name` | `cp_master_data.supplier_stage.supplier_name` |
| `supplier_certification_detail` | `cp_master_data.reltio_ingest.SupplierCertificationProgramAssociation` |
| `direct_customer_profile` | `cp_master_data.customer_stage.direct_customer_profile` |
| `direct_customer_detail` | `cp_master_data.customer_stage.direct_customer_detail` |
| `shipping_point_detail` | `ZDS_ZXI1_SHPT_ATTR_TEXT` (S4 MDG, excl. `ODQ_CHANGEMODE='D'`) + `yds_mdg_yshippnt_attr_text` (MDG legacy, excl. plant_code_mapping entries) |
| `storage_location` | `cp_master_data.location_stage.storage_location` (aggregates `ZDS_LGORT_ATTR_TEXT` + `YDS_MDG_0STOR_LOC_ATTR_TEXT`) |

**Report label**: *"Count check between source and target"* with amber badge *"Expected: 161, Got: 500"*

---

## 4. Technical Architecture

```
run-tests.sh
├── dbt test --target adb_cp_dev1         ← runs all tests on Databricks
│
├── Log parser (bash)
│   ├── FAIL lines  → classify by test name pattern → VIEW_NAME + VALIDATION_TYPE
│   └── ERROR lines → detect compilation / DB / missing-package / column-not-found errors
│
├── Count detail enrichment (python3)
│   └── Reads compiled SQL from target/compiled/
│       → Connects to Databricks via HTTP (REST SQL API)
│       → Returns "Expected: X, Got: Y"
│
├── Sort + re-number (sort + awk)
│   └── Sorts all error rows alphabetically by view name
│       Re-applies row numbers and alternating row colours
│
└── Report assembly (python3)
    ├── Reads report-template.html
    ├── Substitutes {{PLACEHOLDERS}} with live metrics + rows + badges + log
    └── Writes report.html → sent via Outlook COM (PowerShell)
```

### Key files

| File | Role |
|------|------|
| `run-tests.sh` | Master orchestration — 345 lines of bash |
| `models/schema.yml` (×3) | Test declarations per domain (supplier / customer / location) |
| `macros/test_source_count_matches.sql` | Custom dbt test macro — generic source ↔ target count comparison |
| `report-template.html` | HTML email template with `{{PLACEHOLDER}}` tokens |
| `dbt_project.yml` | Project config — per-domain `+schema` routing to Unity Catalog |
| `profiles.yml` | Databricks connection (host, HTTP path, PAT token) |

### dbt packages used

| Package | Used for |
|---------|----------|
| `dbt_expectations` | `expect_columns_to_exist` column completeness test |
| `dbt_utils` | Utility macros (de-dup helpers, expression tests) |
| `dbt_date` | Date/time utility macros |

---

## 5. Inputs

| Input | Value |
|-------|-------|
| dbt target | `adb_cp_dev1` (command-line arg, defaults to `adb_cp_dev1`) |
| Databricks workspace | `adb-4279446844674604.4.azuredatabricks.net` |
| Unity Catalog database | `cp_master_data` |
| Test definitions | `models/*/schema.yml` |
| HTML template | `report-template.html` |
| Email recipient | `brindha.gopu@intel.com` |

---

## 6. Output

### report.html (HTML email)

| Section | Content |
|---------|---------|
| **Header** | Target name, run timestamp, PASS / FAIL status badge |
| **Metrics bar** | Total tests · Passed · Errors · Warnings · Duration |
| **Error breakdown** | Data Quality Issues · Compilation Errors · Database Errors |
| **Views tested** | Colour-coded badges per domain (Supplier / Customer / Location) |
| **Issue detail table** | Sorted by view name · columns: # · View · Test · Type · Description · Fix SQL |
| **Raw log** | First 500 lines of dbt output (collapsible) |

**Email subject**: `dbt Tests adb_cp_dev1 — Pass:N Error:N Warn:N`

### Error classification in the report

| Badge colour | Error type | Typical cause |
|---|---|---|
| 🟡 Yellow | Data Quality | NOT NULL / Unique / Count mismatch |
| 🔴 Red | View Not Found | View not deployed (`dbt run` needed) |
| 🔴 Red | Column Not Found | Schema drift — column renamed/dropped |
| 🔴 Red | Missing Package | `dbt deps` not run |
| 🔴 Red | Compilation Error | YAML syntax / Jinja error |
| 🔴 Red | Database Error | Databricks connection or SQL error |

### Log file

Stored as `logs/dbt-test-results-adb_cp_dev1-<YYYYMMDD-HHMMSS>.txt` — last **7 runs** retained automatically.

---

## 7. Advantages

### Developer / QA
- **Zero manual steps** — one command runs, reports, and emails
- **Self-diagnosing failures** — each error row says what happened, why, and exactly what to run to fix it
- **Count detail at a glance** — *"Expected: 161, Got: 500"* means no manual cross-querying to understand magnitude of a count drift
- **Sorted by view name** — all issues for the same view are grouped together; easy to triage domain by domain

### Engineering governance
- **Schema drift detection** — column completeness check catches any deployment that differs from the mapping spec
- **Source-to-target lineage verified** — count checks are wired directly to the actual upstream stage/ingest tables, not estimates
- **Multi-source UNION-ALL support** — custom `source_count_sql` parameter handles views that aggregate two ingest tables (e.g. S4 MDG + MDG legacy for shipping point)
- **Test metadata** — every test has a `name`, `meta.description`, and `test_category: count_check` for future reporting/filtering

### Operations
- **Automatic log rotation** — only the 7 most-recent log files are kept; no disk bloat
- **Outlook-native email** — no SMTP config needed; delivered from the user's corporate mailbox
- **Template-driven report** — `report-template.html` can be restyled without touching the script logic

### Extensibility
- Adding a new view = add a `.sql` model + `schema.yml` entry; the report and email automatically include it
- Supporting a new domain = add a subfolder under `models/` with its own `schema.yml`; `dbt_project.yml` routes it to the right Unity Catalog schema
- Custom count logic = use `source_count_sql` in `schema.yml` without any macro changes

---

## 8. Running the Tests

```bash
# Standard run (adb_cp_dev1 target)
./run-tests.sh adb_cp_dev1

# Prerequisites (first time)
dbt deps          # install dbt_expectations, dbt_utils, dbt_date packages
dbt debug         # verify Databricks connection
```

Output files produced:
- `report.html` — email-ready HTML report (also auto-sent)
- `logs/dbt-test-results-adb_cp_dev1-<timestamp>.txt` — raw dbt log
