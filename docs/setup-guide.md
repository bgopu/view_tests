# dbt View Test Automation — Setup Guide

**Project:** Intel CP Master Data View Validation  
**Repo:** https://dev.azure.com/EnterpriseCloudAnalytics/mdsup/_git/view-tests  
**Contact:** Brindha Gopu (brindha.gopu@intel.com)

---

## What This Project Does

Automates data quality testing for CP zone views (`cp_master_data.<domain>_cp.intelcorporate_<view>`) using dbt.  
Each view gets 3 tests: column existence check, duplicate check, and row count check against the source table.  
An AI agent (GitHub Copilot) can add new views automatically by reading transformation SQL from Azure DevOps and column mappings from Excel docs.

---

## Prerequisites — Install Once

| Tool | Download |
|------|----------|
| Python 3.11+ | https://www.python.org/downloads/ |
| Git | https://git-scm.com/downloads |
| VS Code | https://code.visualstudio.com/ |
| GitHub Copilot extension | VS Code → Extensions → search "GitHub Copilot" |

> GitHub Copilot requires a paid license. Request a seat from your GitHub org admin.

---

## Step 1 — Clone the Repo

```
git clone https://dev.azure.com/EnterpriseCloudAnalytics/mdsup/_git/view-tests
cd view-tests
```

---

## Step 2 — Set Up Python Environment

**Windows (PowerShell):**
```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install dbt-databricks openpyxl pyyaml
```

**Mac / Linux:**
```bash
python3 -m venv .venv
source .venv/bin/activate
pip install dbt-databricks openpyxl pyyaml
```

---

## Step 3 — Install dbt Packages

```
dbt deps
```

---

## Step 4 — Add profiles.yml

Create a file named `profiles.yml` in the project root.  
**Get this file from Brindha** — it contains Databricks credentials and must NOT be committed to git.

```yaml
view_tests:
  target: adb_cp_dev1
  outputs:
    adb_cp_dev1:
      type: databricks
      catalog: cp_master_data
      schema: supplier_cp
      host: <databricks-host>
      http_path: <http-path>
      token: <your-databricks-token>
      threads: 4
```

---

## Step 5 — Run Tests

```
dbt test --target adb_cp_dev1
```

Or use the full test script (generates an HTML report):
```bash
./run-tests.sh adb_cp_dev1          # bash / WSL / Mac
```

Test report is saved to `logs/` and `report.html`.

---

## Adding a New View Using AI (GitHub Copilot)

1. Open the project folder in VS Code
2. Open Copilot Chat: **Ctrl+Alt+I**
3. Start the session:
   > *"refer to devops-repo-reference.md for project context"*
4. Add the view:
   > *"Add view `<view_name>` from domain `<Customer / Item / Supplier / Location>`, PAT is `<your ADO PAT>`"*
5. Copilot will automatically:
   - Fetch the transformation SQL from Azure DevOps
   - Read column mappings from the Excel doc in `docs/`
   - Create the model SQL file and schema.yml tests
6. Run tests to validate:
   ```
   dbt test --target adb_cp_dev1
   ```
7. Commit and push:
   ```
   git add .
   git commit -m "Add intelcorporate_<view_name>"
   git push origin main
   ```

---

## Getting Your ADO PAT (for adding views)

1. Go to https://dev.azure.com/EnterpriseCloudAnalytics
2. Click your profile icon (top right) → **Personal Access Tokens**
3. Click **New Token**
4. Scope: **Code → Read**
5. Copy the token — use it when prompted by Copilot

---

## Domain Reference

| Domain | dbt models folder | dbt schema |
|--------|-------------------|------------|
| Item | models/item/ | item_cp |
| Supplier | models/supplier/ | supplier_cp |
| Customer | models/customer/ | customer_cp |
| Location | models/location/ | location_cp |
| Finance | models/finance/ | finance_cp |
| Commodity | models/commodity/ | commodity_cp |
| Calendar | models/calendar/ | calendar_cp |

---

## Views Currently Implemented

| Domain | View |
|--------|------|
| Customer | intelcorporate_direct_customer_profile |
| Customer | intelcorporate_direct_customer_detail |
| Customer | intelcorporate_sales_organization |
| Item | intelcorporate_material_plant |
| Item | intelcorporate_material_characteristic_value |
| Supplier | intelcorporate_supplier_business_organization_name |
| Supplier | intelcorporate_supplier_certification_detail |
| Location | intelcorporate_storage_location |
| Location | intelcorporate_shipping_point_detail |
