SELECT
L.LAND1  as country_cd,
L.TXTSH  as country_nm,
L.TXTLG  as country_long_nm,
L.WAERS  as currency_cd,
L.ADDRS  as address_layout_txt,
L.CURHA  as intel_trade_currency_cd,
L.DATFM  as date_format_cd,
L.INTCA  as international_standard_organization_country_two_cd,
L.INTCA3  as international_standard_organization_country_three_cd,
L.INTCN  as intra_state_country_cd,
L.INTCN3  as international_standard_organization_country_nbr,
L.KURST  as exchange_rate_type_cd,
L.LANDA  as alternate_country_cd,
L.LANDK  as vehicle_country_cd,
L.LKVRZ  as foreign_trade_statistics_cd,
L.LNPLZ  as postal_code_length_nbr,
L.PRPLZ  as post_office_box_rule_cd,
L.XPLPF as post_office_box_required_ind,
L.XADDR  as print_country_name_ind,
L.XDEZP  as decimal_point_format_cd,
L.XEGLD  as european_union_member_ind,
L.XMWSN  as net_tax_base_ind,
L.XSKFN  as net_discount_base_ind,
L.XXINVE  as capital_goods_ind,
L.X_NATIO  as country_nationality_nm,
L.X_NATIO50  as country_nationality_long_nm,
L.KALSM  as tax_procedure_cd,
L.SPRAS  as language_cd,
L.ZXI1_MRKT  as country_market_type_cd,
to_date(L.ZXI1_STDT,'yyyyMMdd')  as country_status_effective_start_dt,
to_date(L.ZXI1_ENDT,'yyyyMMdd')  as country_status_effective_end_dt,
L.ZXI1_STS  as country_status_cd,
LL.LATITUDE  as latitude_degree_nbr,
LL.LONGITUDE  as longitude_degree_nbr,
GC.ORDER_NO  as geo_coder_order_nbr,
GC.SRCID  as geo_coder_source_code_id,
GC.EXCL  as exclusive_geo_coder_ind,
PC.ZIPGENE  as postal_cd,
PC.TZONE  as postal_timezone_cd,
PCTZD.DESCRIPT  as postal_timezone_code_dsc,
TZ.TZONE  as country_timezone_cd,
TZD.DESCRIPT  as country_timezone_code_dsc,
TZ.TZONEDFT  as default_timezone_ind,
DC.TELEFFROM  as international_from_dialling_cd,
DC.TELEFTO  as international_to_dialling_cd,
DC.TELEFRM  as from_abroad_digit_delete_ind,
DC.TELEXFROM  as foreign_telex_from_cd,
DC.TELEXTO  as foreign_telex_to_cd,
L.USMD_ENT_CRTD_BY  as create_agent_id,
to_timestamp(split(L.USMD_ENT_CRTD_AT, ".0000000000",2)[0],'yyyyMMddHHmmss')   as create_dtm,
L.USMD_ENT_CHNG_BY as change_agent_id,
to_timestamp(split(L.USMD_ENT_CHNG_AT , ".0000000000",2)[0],'yyyyMMddHHmmss') as change_dtm
FROM cp_master_data.sap_mdg_s4_ingest.ZDS_LAND1_ATTR_TEXT as L
left outer join cp_master_data.sap_mdg_s4_ingest.GEOT005 as LL
on L.LAND1 = LL.LAND1 and L.ODQ_CHANGEMODE!='D' and LL.ODQ_CHANGEMODE!='D'
left outer join cp_master_data.sap_mdg_s4_ingest.GEOCODERS as GC
on L.LAND1 = GC.COUNTRY and GC.ODQ_CHANGEMODE!='D'
left outer join cp_master_data.sap_mdg_s4_ingest.TTZ5Z as PC
on L.LAND1 = PC.LAND1 and PC.ODQ_CHANGEMODE!='D'
left outer join cp_master_data.sap_mdg_s4_ingest.TTZZT as PCTZD
on PC.TZONE = PCTZD.TZONE and PCTZD.LANGU='E' and PCTZD.ODQ_CHANGEMODE!='D'
left outer join cp_master_data.sap_mdg_s4_ingest.TTZ5 as TZ
on L.LAND1 = TZ.LAND1 and TZ.ODQ_CHANGEMODE!='D' and TZ.ODQ_CHANGEMODE!='D'
left outer join cp_master_data.sap_mdg_s4_ingest.TTZZT as TZD
on TZ.TZONE = TZD.TZONE and TZD.LANGU='E' and TZD.ODQ_CHANGEMODE!='D'
left outer join cp_master_data.sap_mdg_s4_ingest.T005K as DC
on L.LAND1 = DC.LAND1 and DC.ODQ_CHANGEMODE!='D'
