{{ config(materialized='view', schema='location_cp') }}
SELECT * FROM cp_master_data.location_cp.intelcorporate_location_complete_detail
