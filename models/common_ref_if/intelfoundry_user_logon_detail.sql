{{ config(materialized='view', schema='common_ref_if') }}
SELECT * FROM cp_master_data.common_ref_if.intelfoundry_user_logon_detail
