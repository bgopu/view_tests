{{ config(materialized='view', schema='supplier_cp') }}
SELECT * FROM cp_master_data.supplier_cp.intelcorporate_supplier_identifier_application_cross_reference
