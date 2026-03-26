{{ config(materialized='view', schema='finance_cp') }}
SELECT * FROM cp_master_data.finance_cp.intelcorporate_finance_document_type
