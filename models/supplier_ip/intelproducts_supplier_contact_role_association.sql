{{ config(materialized='view', schema='supplier_ip') }}
SELECT * FROM cp_master_data.supplier_ip.intelproducts_supplier_contact_role_association

