{{ config(materialized='view', schema='calendar_if') }}
SELECT * FROM cp_master_data.calendar_if.intelfoundry_finance_calendar_day_work_week
