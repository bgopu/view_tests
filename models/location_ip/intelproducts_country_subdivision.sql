SELECT
R.REGIO as country_subdivision_cd,
R.TXTSH as country_subdivision_nm,
R.LAND1 as country_cd,
L.TXTSH as country_nm,
G.LATITUDE as latitude_degree_nbr,
G.LONGITUDE as longitude_degree_nbr,
T.TZONE as timezone_cd,
T.TZONEDFT as default_timezone_ind,
R.ZXI1_STAT as country_subdivision_status_cd,
to_date(R.ZXI1_STDT, 'yyyyMMdd') as country_subdivision_status_start_dt,
to_date(R.ZXI1_ENDT, 'yyyyMMdd') as country_subdivision_status_end_dt,
R.ZXI1_ISI as industry_standard_ind,
R.USMD_ENT_CRTD_BY as create_agent_id,
to_timestamp(split(R.USMD_ENT_CRTD_AT, ".0000000000",2)[0],'yyyyMMddHHmmss')   as create_dtm,
R.USMD_ENT_CHNG_BY as change_agent_id,
to_timestamp(split(R.USMD_ENT_CHNG_AT , ".0000000000",2)[0],'yyyyMMddHHmmss') as change_dtm
FROM cp_master_data.sap_mdg_s4_ingest.ZDS_REGIO_ATTR_TEXT as R
left outer join cp_master_data.sap_mdg_s4_ingest.ZDS_LAND1_ATTR_TEXT as L
on R.LAND1= L.LAND1 and R.odq_changemode!='D' and L.odq_changemode!='D'
left outer join cp_master_data.sap_mdg_s4_ingest.GEOT005S as G
on R.LAND1 = G.LAND1
and R.REGIO = G.bland and G.odq_changemode!='D'
left outer join cp_master_data.sap_mdg_s4_ingest.TTZ5S as T
on R.LAND1 = T.LAND1
and R.REGIO = T.BLAND and T.odq_changemode!='D'
