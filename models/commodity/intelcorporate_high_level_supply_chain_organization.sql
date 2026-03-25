{{ config(materialized='view', schema='commodity_cp') }}
SELECT * FROM cp_master_data.commodity_cp.intelcorporate_high_level_supply_chain_organization
