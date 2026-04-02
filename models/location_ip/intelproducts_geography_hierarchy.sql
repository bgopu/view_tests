SELECT
l1.PARENT_VALUE AS geography_type_cd,
geo_typ.TXTLG as geography_type_nm,
l2.PARENT_VALUE AS geography_cd,
geo.zxi1_gstc as geography_short_cd,
geo.TXTLG as geography_nm,
l3.PARENT_VALUE AS sub_geography_cd,
sub_geo.TXTLG as sub_geography_nm,
l3.CHILD_VALUE AS country_cd,
cntr.TXTSH as country_nm,
cntr.TXTLG as country_long_nm,
cntr.ZXI1_STS as country_status_cd,
'S4 MDG' as source_system_nm,
'CountryLevel' as hierarchy_level_nm,
l1.eca_ingest_update_utc_dtm AS change_dtm
FROM cp_master_data.sap_mdg_s4_ingest.ZDS_ZXI1_GEOHRY_ATTR_TEXT AS l1 INNER JOIN cp_master_data.sap_mdg_s4_ingest.ZDS_ZXI1_GEOHRY_ATTR_TEXT AS l2
ON l1.ZXI1_GETY = l2.ZXI1_GETY
AND l1.CHILD_FIELDNAME = l2.PARENT_FIELDNAME
AND l1.CHILD_VALUE = l2.PARENT_VALUE
AND l1.PARENT_VALUE='GL'
AND l1.ODQ_CHANGEMODE!='D' and l2.ODQ_CHANGEMODE!='D'
INNER JOIN cp_master_data.sap_mdg_s4_ingest.ZDS_ZXI1_GEOHRY_ATTR_TEXT AS l3
ON l1.ZXI1_GETY = l3.ZXI1_GETY
AND l2.CHILD_FIELDNAME = l3.PARENT_FIELDNAME
AND l2.CHILD_VALUE = l3.PARENT_VALUE
and l3.ODQ_CHANGEMODE!='D'
LEFT OUTER JOIN cp_master_data.sap_mdg_s4_ingest.ZDS_ZXI1_GETY_ATTR_TEXT AS geo_typ
ON l1.PARENT_VALUE = geo_typ.ZXI1_GETY
and geo_typ.ODQ_CHANGEMODE!='D'
LEFT OUTER JOIN cp_master_data.sap_mdg_s4_ingest.ZDS_ZXI1_GECD_ATTR_TEXT AS geo
ON l2.PARENT_VALUE = geo.zxi1_gecd and geo.ODQ_CHANGEMODE!='D'
LEFT OUTER JOIN cp_master_data.sap_mdg_s4_ingest.ZDS_ZXI1_SBGO_ATTR_TEXT AS sub_geo
ON l3.PARENT_VALUE = sub_geo.zxi1_sbgo and sub_geo.ODQ_CHANGEMODE!='D'
LEFT OUTER JOIN cp_master_data.sap_mdg_s4_ingest.ZDS_LAND1_ATTR_TEXT AS cntr
ON l3.CHILD_VALUE  = cntr.land1 and cntr.ODQ_CHANGEMODE!='D'
