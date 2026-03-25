{{ config(materialized='view', schema='customer_ip') }}
SELECT * FROM cp_master_data.customer_ip.intelproducts_customer_identifier_application_system_map
