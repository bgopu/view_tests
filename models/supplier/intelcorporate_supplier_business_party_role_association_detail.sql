{{ config(materialized='view', schema='supplier_cp') }}
SELECT * FROM cp_master_data.supplier_cp.intelcorporate_supplier_business_party_role_association_detail
