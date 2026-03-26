{{ config(materialized='view', schema='finance_if') }}
SELECT * FROM cp_master_data.finance_if.intelfoundry_functional_area
