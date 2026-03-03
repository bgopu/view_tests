{{
  config(
    materialized='view',
    schema='item_cp'
  )
}}

-- Intel Corporate Material Plant
-- Domain: Item | Zone: CP (Corporate)
-- Source: MASTER_DATA.ITEM_ANALYSIS.MATERIAL_PLANT (RoR)
-- Full Path: cp_master_data.item_cp.intelcorporate_material_plant
SELECT *
FROM cp_master_data.item_cp.intelcorporate_material_plant
