{{ config(materialized='view', schema='commodity_ip') }}
SELECT * FROM cp_master_data.commodity_ip.intelproducts_spends_category_details
