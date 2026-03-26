{{ config(materialized='view', schema='finance_cp') }}
SELECT * FROM cp_master_data.finance_cp.intelcorporate_cost_element_reconciliation
