SELECT * EXCEPT (segregation_type_cd) FROM cp_master_data.location_stage.shipping_point_detail
WHERE segregation_type_cd in ('IP','')
