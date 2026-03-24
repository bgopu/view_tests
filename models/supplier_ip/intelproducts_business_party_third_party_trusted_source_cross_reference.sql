{{ config(materialized='view', schema='supplier_ip') }}
SELECT * FROM cp_master_data.supplier_ip.intelproducts_business_party_third_party_trusted_source_cross_reference

