{{ config(materialized='view', schema='finance_ip') }}
SELECT * FROM cp_master_data.finance_ip.intelproducts_functional_area
