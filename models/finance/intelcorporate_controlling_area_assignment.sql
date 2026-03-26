{{ config(materialized='view', schema='finance_cp') }}
SELECT * FROM cp_master_data.finance_cp.intelcorporate_controlling_area_assignment
