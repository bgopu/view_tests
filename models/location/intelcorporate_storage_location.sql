{{
  config(
    materialized='view',
    schema='location_cp'
  )
}}

-- Intel Corporate Storage Location Detail
-- Zone: CP (Corporate)
-- Domain: Location
-- Source: storage location and address attribute tables
SELECT *
FROM cp_master_data.location_cp.intelcorporate_storage_location
