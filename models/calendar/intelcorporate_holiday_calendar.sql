{{ config(materialized='view', schema='calendar_cp') }}
SELECT * FROM cp_master_data.calendar_cp.intelcorporate_holiday_calendar
