{{
  config(
    materialized='view',
    schema='supplier_cp'
  )
}}

-- Intel Corporate Supplier Business Organization Name
-- Zone: CP (Corporate)
-- Source: supplier_name base table
SELECT * 
FROM cp_master_data.supplier_cp.intelcorporate_supplier_business_organization_name