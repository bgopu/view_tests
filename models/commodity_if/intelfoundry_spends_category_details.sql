{{ config(materialized='view', schema='commodity_if') }}
SELECT * FROM cp_master_data.commodity_if.intelfoundry_spends_category_details
