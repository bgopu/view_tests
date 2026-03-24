{{ config(materialized='view', schema='supplier_if') }}
SELECT * FROM cp_master_data.supplier_if.intelfoundry_physical_address_usage_location_association
