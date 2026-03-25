{{ config(materialized='view', schema='customer_cp') }}
SELECT * FROM cp_master_data.customer_cp.intelcorporate_foundry_customer_planning_hierarchy
