{{ config(materialized='view', schema='commodity_if') }}
SELECT * FROM cp_master_data.commodity_if.intelfoundry_high_level_supply_chain_organization
