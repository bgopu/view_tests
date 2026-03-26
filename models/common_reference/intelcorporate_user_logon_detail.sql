{{ config(materialized='view', schema='common_reference_cp') }}
SELECT * FROM cp_master_data.common_reference_cp.intelcorporate_user_logon_detail
