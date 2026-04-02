select
ZXI1_SITE as intel_site_cd,
TXTMI as intel_site_nm,
to_date(ZXI1_STDT,'yyyyMMdd')  as intel_site_effective_start_dt,
to_date(ZXI1_ENDT,'yyyyMMdd')  as intel_site_effective_end_dt,
ZXI1_STS as intel_site_status_cd,
ZXI1_VTIN as intel_site_virtual_ind,
LAND_SITE as intel_site_country_cd,
REGIO_SIT as intel_site_country_subdivision_cd,
USMD_ENT_CRTD_BY as create_agent_id,
to_timestamp(split(USMD_ENT_CRTD_AT, ".0000000000",2)[0],'yyyyMMddHHmmss')   as create_dtm,
USMD_ENT_CHNG_BY as change_agent_id,
to_timestamp(split(USMD_ENT_CHNG_AT , ".0000000000",2)[0],'yyyyMMddHHmmss') as change_dtm
FROM cp_master_data.sap_mdg_s4_ingest.ZDS_ZXI1_SITE_ATTR_TEXT where ODQ_CHANGEMODE!='D'
