{{ config(materialized='view', schema='customer_cp') }}
SELECT * FROM cp_master_data.customer_cp.intelcorporate_customer_supply_chain_planning_hierarchy
