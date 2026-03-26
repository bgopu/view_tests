{{ config(materialized='view', schema='common_ref_ip') }}
SELECT * FROM cp_master_data.common_ref_ip.intelproducts_user_logon_detail
