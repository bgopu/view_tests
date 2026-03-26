{{ config(materialized='view', schema='common_ref_cp') }}
SELECT * FROM cp_master_data.common_ref_cp.intelcorporate_user_logon_detail
