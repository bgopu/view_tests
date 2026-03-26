{{ config(materialized='view', schema='finance_cp') }}
SELECT * FROM cp_master_data.finance_cp.intelcorporate_currency_exchange_rate_local
