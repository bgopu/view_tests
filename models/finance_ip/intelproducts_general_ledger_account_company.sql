{{ config(materialized='view', schema='finance_ip') }}
SELECT * FROM cp_master_data.finance_ip.intelproducts_general_ledger_account_company
