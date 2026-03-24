# Azure DevOps Repo Reference
# Used by the AI agent to look up transformation SQL when adding new views.
# INPUT REQUIRED each session: PAT token (never stored here for security)
# Ask the user: "Please provide your Azure DevOps PAT"

## !! IMPORTANT: Branch / Environment Rule
# Always fetch SQL from branch: **main1** (this is the dev1 environment branch)
# Add `&versionDescriptor.version=main1&versionDescriptor.versionType=branch` to every ADO API call
# Example: ...&api-version=7.0&versionDescriptor.version=main1&versionDescriptor.versionType=branch

---

## Step-by-step: Adding a new view

### 1. Get PAT from user, then fetch the SQL file:
```powershell
$p = "<USER_PAT>"
$t = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(":$p"))
$h = @{Authorization="Basic $t"}
$uri = "https://dev.azure.com/CPCloudAnalytics/<PROJECT>/_apis/git/repositories/<REPO>/items?path=/transformation_sql_scripts/<DOMAIN>/cp/<view_name>.sql&api-version=7.0&versionDescriptor.version=main1&versionDescriptor.versionType=branch"
(Invoke-WebRequest -Uri $uri -Headers $h -UseBasicParsing).Content
```

### 2. From the SQL, extract:
  - `source_schema`  → the catalog.schema in the FROM clause (e.g. `cp_master_data.sap_ecc_ingest`)
  - `source_table`   → the table name (e.g. `marc`)
  - `where_clause`   → any WHERE filter (e.g. `odq_changemode <> 'D'`); most CP views have NONE
  - If UNION ALL of multiple sources → use `source_count_sql` instead

### 3. Get column list from the Excel mapping doc (see table below), read the correct sheet.
  - Column names from mapping doc → used for `expect_columns_to_exist` test
  - NOT from SQL aliases (SQL may rename or add columns outside the spec)

### 4. Create/update:
  - `models/<domain>/intelcorporate_<view_name>.sql`
  - `models/<domain>/intelcorporate_<view_name>.yml`  (one yml per view — 3 tests: expect_columns_to_exist, no_duplicates, source_count_matches)
  - `dbt_project.yml`  ensure domain entry: `<domain>: +schema: <domain>_cp`

### 5. Natural key for no_duplicates → check mapping doc "Primary Key" column or use item_id+plant_cd pattern

---

## How to use

---

## Domain → Project / Repo / SQL folder (VERIFIED March 2026)

| Domain    | ADO Project  | Repo               | SQL domain folder | dbt models folder    | dbt schema        |
|-----------|--------------|--------------------|-------------------|----------------------|-------------------|
| Item      | cp-mditem    | cp-mditem-views    | mditem            | models/item/         | item_cp           |
| Supplier  | cp-mdsup     | cp-mdsup-views     | mdsup             | models/supplier/     | supplier_cp       |
| Customer  | cp-mdcus     | cp-mdcus-views     | mdcus             | models/customer/     | customer_cp       |
| Location  | cp-mdref     | cp-mdref-views     | mdref             | models/location/     | location_cp       |
| Commodity | cp-mdref     | cp-mdref-views     | mdref             | models/commodity/    | commodity_cp      |
| Finance   | cp-mdfin     | cp-mdfin-views     | mdfin             | models/finance/      | finance_cp        |
| Calendar  | cp-mdref     | cp-mdref-views     | mdref             | models/calendar/     | calendar_cp       |

ADO org: `CPCloudAnalytics`
API base: `https://dev.azure.com/CPCloudAnalytics`

Full SQL path pattern:
  `/transformation_sql_scripts/<SQL domain folder>/cp/<view_snake_case>.sql`

API fetch command (always use main1 branch for dev1 env):
  `$uri = "https://dev.azure.com/CPCloudAnalytics/<ADO Project>/_apis/git/repositories/<Repo>/items?path=/transformation_sql_scripts/<SQL domain folder>/cp/<view>.sql&api-version=7.0&versionDescriptor.version=main1&versionDescriptor.versionType=branch"`

Example — Item → material_plant:
  Project=cp-mditem  Repo=cp-mditem-views  folder=mditem  file=material_plant.sql
  → `/transformation_sql_scripts/mditem/cp/material_plant.sql`

---

## Column Mapping Excel files (in docs/)

| Domain     | Excel file in docs/                                                               | Notes                          |
|------------|-----------------------------------------------------------------------------------|--------------------------------|
| Item (RoR) | IAO- MD RoR Intel Foundry Item Views Column Level Mapping.xlsx                    | Sheet name = view display name |
| Item (1RoR)| IAO- MD 1RoR Intel Foundry Item Views Column Level Mapping.xlsx                   |                                |
| Supplier   | IAO- MD RoR Supplier Master Views Column Level Mapping.xlsx                       |                                |
| Customer   | IAO- MD RoR Intel Foundry Customer Master Views Column Level Mapping.xlsx         |                                |
| Location   | IAO- MD RoR Location Views Column Level Mapping.xlsx                              |                                |
| Commodity  | IAO- MD RoR Commodity Views Column Level Mapping.xlsx                             |                                |
| Finance    | IAO- MD RoR Finance Master Views Column Level Mapping.xlsx                        |                                |
| Calendar   | IAO- MD RoR Calendar Views Column Level Mapping.xlsx                              |                                |

Reading columns from Excel (Python):
```python
import openpyxl
wb = openpyxl.load_workbook(r'docs/<file>.xlsx', read_only=True)
ws = wb['<Sheet Name>']   # sheet = view display name e.g. 'Material Plant'
cols = []
for i, row in enumerate(ws.iter_rows(values_only=True)):
    if i < 6: continue   # skip header rows
    if row[2] and row[3]:  # col[2]=column_name, col[3]=data_type, col[4]=nullable
        cols.append((str(row[2]).strip().lower(), str(row[3]).strip().lower(), row[4]))
```

---

## dbt Project Conventions

### model SQL template
```sql
{{ config(materialized='view', schema='<domain>_cp') }}
SELECT * FROM cp_master_data.<domain>_cp.intelcorporate_<view_name>
```

### Per-view yml file — one file per view (3 tests per model)
File: `models/<domain>/intelcorporate_<view_name>.yml`

```yaml
version: 2
models:
- name: intelcorporate_<view_name>
  description: <View description>
  tests:
  - expect_columns_to_exist:           # columns from Excel mapping doc (NOT SQL aliases)
      arguments:
        column_list:
        - col1
        - col2
  - no_duplicates:
      name: duplicate_check_intelcorporate_<view_name>
      config:
        meta:
          description: Duplicate check on <pk_col>
          test_category: duplicate_check
      arguments:
        column_list:
        - <primary_key_col>            # from mapping doc PK columns
  - source_count_matches:
      name: count_check_intelcorporate_<view_name>
      config:
        meta:
          description: Count check between source and target
          test_category: count_check
      arguments:
        source_schema: cp_master_data.<schema>   # simple case: stage table = base table, no fan-out joins
        source_table: <table>
        # where_clause: <filter>               # only if SQL has a WHERE on the driving table
        # source_count_sql: |                  # USE when: UNION ALL, DISTINCT, WHERE filter, or fan-out JOIN
        #   SELECT COUNT(*) as source_row_count FROM (
        #     SELECT DISTINCT ... FROM base_table JOIN lookup ...  WHERE filter
        #   )

### source_count_sql Rules (IMPORTANT)
# 1. NEVER reference a stage VIEW in source_count_sql — always trace back to the base ingest table.
#    Stage views are themselves derived; counting through them defeats the independent check.
#    Wrong:  FROM supplier_stage.supplier_hierarchy  (this is a view)
#    Right:  FROM supplier_stage.supplier_hierarchy_pair  (base table) + type JOIN
#
# 2. Use source_count_sql (not source_table) when the stage SQL has:
#    a) DISTINCT applied at the top level — wrap in SELECT COUNT(*) FROM (SELECT DISTINCT ...)
#    b) Fan-out JOINs — include only the joins that multiply rows (usually the first LEFT JOIN to
#       an association/mapping table). Lookup joins (type, name decode) do not fan out.
#    c) WHERE filters on the driving table — replicate those filters
#    d) UNION ALL / CTE combinations — replicate the full row-generating logic
#
# 3. Use simple source_table only when:
#    - Stage SQL is SELECT * / SELECT cols FROM single_stage_base_table with no DISTINCT, no WHERE
#    - All JOINs are LEFT JOINs to decode/lookup tables (one row per FK value guaranteed)
  config:
    meta:
      domain: <Domain>
      zone: CP
      release: R3
      legacy_or_iao: IAO
      full_path: cp_master_data.<domain>_cp.intelcorporate_<view_name>
  columns:
  - name: <col_name>
    description: <description>
    data_type: string
```

### dbt_project.yml — add domain entry
```yaml
models:
  view_tests:
    <domain>:
      +schema: <domain>_cp
```

### CP view full path pattern
  `cp_master_data.<domain>_cp.intelcorporate_<view_name>`

---

## Known source schema patterns (from verified DevOps SQL)

| View                                    | source_schema                              | source_table                          | where_clause        |
|-----------------------------------------|--------------------------------------------|---------------------------------------|---------------------|
| material_plant                          | cp_enterprise_general.sap_ecc_ingest       | marc                                  | none                |
| supplier_business_organization_name     | cp_master_data.supplier_stage              | supplier_name                         | none (stage handles)|
| supplier_certification_detail           | cp_master_data.reltio_ingest               | SupplierCertificationProgramAssociation| none               |
| direct_customer_profile                 | cp_master_data.customer_stage              | direct_customer_profile               | none                |
| direct_customer_detail                  | cp_master_data.customer_stage              | direct_customer_detail                | none                |
| storage_location                        | cp_master_data.location_stage              | storage_location                      | none                |
| shipping_point_detail                   | multi-source (source_count_sql)            | see location/schema.yml               | complex             |

---

## Notes
- All CP zone views: `cp_master_data.<domain>_cp.intelcorporate_<view_name>`
- Roadmap of all views: docs/Roadmap_view_list.csv
- Column list for expect_columns_to_exist → always trust Excel mapping doc, NOT SQL aliases
- SQL aliases may differ (e.g. SQL uses `material_consumption_indication_cd`, mapping doc uses `inventory_class_cd`)
- source_count table may differ from CP view source (e.g. marc not item_analysis) — always verify from DevOps SQL
