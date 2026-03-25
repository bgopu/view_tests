{{ config(materialized='view', schema='calendar_ip') }}
SELECT * FROM cp_master_data.calendar_ip.intelproducts_timezone_converter
