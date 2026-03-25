{{ config(materialized='view', schema='commodity_if') }}
SELECT * FROM cp_master_data.commodity_if.intelfoundry_commodity_business_activity_detail
