{{ config(materialized='view', schema='customer_ip') }}
SELECT * FROM cp_master_data.customer_ip.intelproducts_direct_customer_partner_business_organization
