{{ config(materialized='view', schema='location_if') }}
SELECT * FROM cp_master_data.location_if.intelfoundry_shipping_point_detail
