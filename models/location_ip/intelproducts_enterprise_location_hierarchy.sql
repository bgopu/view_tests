select * except(segregation_type_cd) from cp_master_data.location_stage.enterprise_location_hierarchy where segregation_type_cd in ('IP','')
