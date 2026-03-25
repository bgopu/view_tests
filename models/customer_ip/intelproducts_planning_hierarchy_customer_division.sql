{{ config(materialized='view', schema='customer_ip') }}
SELECT * FROM cp_master_data.customer_ip.intelproducts_planning_hierarchy_customer_division
