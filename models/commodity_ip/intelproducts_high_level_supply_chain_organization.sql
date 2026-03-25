{{ config(materialized='view', schema='commodity_ip') }}
SELECT * FROM cp_master_data.commodity_ip.intelproducts_high_level_supply_chain_organization
