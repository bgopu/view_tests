{{ config(materialized='view', schema='item_cp') }}
SELECT * FROM cp_master_data.item_cp.intelcorporate_material_characteristic_value
