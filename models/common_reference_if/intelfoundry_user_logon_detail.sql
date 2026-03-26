{{ config(materialized='view', schema='common_reference_if') }}
SELECT * FROM cp_master_data.common_reference_if.intelfoundry_user_logon_detail
