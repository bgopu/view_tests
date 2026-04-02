select * except(segregation_type_cd) from cp_master_data.location_stage.storage_location where segregation_type_cd in ('IP','')
