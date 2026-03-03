{{
  config(
    materialized='view',
  )
}}

-- Intel Corporate Direct Customer Detail
-- Zone: CP (Corporate)
-- Domain: Customer
-- Source: customer sales area, partner, address, and classification data from KNVV, KNVP and related tables
SELECT *
FROM cp_master_data.customer_cp.intelcorporate_direct_customer_detail
