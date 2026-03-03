{{
  config(
    materialized='view',
  )
}}

-- Intel Corporate Direct Customer Profile
-- Zone: CP (Corporate)
-- Domain: Customer
-- Source: customer profile core attributes from KNA1 and related tables
SELECT *
FROM cp_master_data.customer_cp.intelcorporate_direct_customer_profile
