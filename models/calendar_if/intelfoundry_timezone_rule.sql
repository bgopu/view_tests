{{ config(materialized='view', schema='calendar_if') }}
SELECT * FROM cp_master_data.calendar_if.intelfoundry_timezone_rule
