{{ config(materialized='view', schema='customer_cp') }}
SELECT * FROM cp_master_data.customer_cp.intelcorporate_direct_customer_partner_business_organization
