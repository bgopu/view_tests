{{ config(materialized='view', schema='commodity_cp') }}
SELECT * FROM cp_master_data.commodity_cp.intelcorporate_commodity_general_ledger_assignment_category_detail
