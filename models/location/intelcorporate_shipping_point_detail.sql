{{
  config(
    materialized='view',
  )
}}

-- Intel Corporate Shipping Point Detail
-- Zone: CP (Corporate)
-- Domain: Location
-- Source: shipping point attribute and plant association tables
SELECT *
FROM cp_master_data.location_cp.intelcorporate_shipping_point_detail
