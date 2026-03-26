{{ config(materialized='view', schema='finance_if') }}
SELECT * FROM cp_master_data.finance_if.intelfoundry_general_ledger_account_company
