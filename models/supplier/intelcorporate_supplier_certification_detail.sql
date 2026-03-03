{{
  config(
    materialized='view',
    schema='supplier_cp'
  )
}}

-- Intel Corporate Supplier Certification Detail
-- Zone: CP (Corporate)
-- Source: supplier_certification_program_association base table
SELECT * 
FROM cp_master_data.supplier_cp.intelcorporate_supplier_certification_detail