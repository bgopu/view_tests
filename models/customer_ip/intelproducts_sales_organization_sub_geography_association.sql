{{ config(materialized='view', schema='customer_ip') }}
SELECT * FROM cp_master_data.customer_ip.intelproducts_sales_organization_sub_geography_association
