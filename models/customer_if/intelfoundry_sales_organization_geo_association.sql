{{ config(materialized='view', schema='customer_if') }}
SELECT * FROM cp_master_data.customer_if.intelfoundry_sales_organization_geo_association
