{{ config(materialized='view', schema='common_reference_ip') }}
SELECT * FROM cp_master_data.common_reference_ip.intelproducts_user_logon_detail
