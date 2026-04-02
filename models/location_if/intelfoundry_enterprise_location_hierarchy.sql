{{ config(materialized='view', schema='location_if') }}
SELECT * FROM cp_master_data.location_if.intelfoundry_enterprise_location_hierarchy
