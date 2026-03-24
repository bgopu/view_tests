{{ config(materialized='view', schema='supplier_if') }}
SELECT * FROM cp_master_data.supplier_if.intelfoundry_supplier_electronic_address_detail
