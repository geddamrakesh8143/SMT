
{{
    config(
        materialized='table'
    )
}}

with datamart_generic_dim_fac as (

    select * from {{ ref('GENERIC_DIM_FAC') }}
  
),

datamart_generic_dim_haul_site_route as (

    select * from {{ ref('GENERIC_DIM_HAUL_SITE_ROUTE') }} 
),

mas_ods_artservc as (

    select * from {{ ref('ODS_ARTSERVC') }}
  
),


datamart_data_services_cust_agrmt as (

    select * from {{ ref('DATA_SERVICES_CUST_AGRMT') }}
),

datamart_data_services_cust_agrmt_srvc_line_item as (

    select * from {{ ref('DATA_SERVICES_CUST_ARGMT_SRVC_LINE_ITEM') }} where ENT_SRVC_SUB_CTGRY_CD IS NOT NULL
),

ocs_ods_tn_site_company as (

    select * from {{ ref('ODS_TN_SITE_COMPANY') }}
  
),

ocs_ods_tp_site as (

    select * from  {{ ref('ODS_TP_SITE') }}
  
),

presentation_common_dim_cust_agrmt_vw as (

    select * from {{ ref('COMMON_DIM_CUST_AGRMT_VW') }}
  
),

reference_ods_st_sublob_material_config as (

    select * from {{ ref('ODS_ST_SUBLOB_MATERIAL_CONFIG') }}
  
),

resiaddress_ods_address_master_cleansed as (

    select * from {{ source('resiaddress_ods', 'address_master_cleansed') }}
  
),

resiaddress_ods_parcel_service_day_vw as (

    select * from {{ ref('ODS_PARCEL_SERVICE_DAY_VW') }} 
),

resiaddress_ods_parcel_zone as (

    select * from {{ ref('ODS_PARCEL_ZONE') }}

),

resicontract_ods_pda_corelogic as (

    select * from {{ ref('ODS_PDA_CORELOGIC') }}

),

resicontract_ods_geo_zone as (

    select * from {{ ref('ODS_GEO_ZONE') }}
  
),

resicontract_ods_mas_smarty_address_vw as (

    select * from {{ source('resicontract_ods', 'mas_smarty_address_vw') }}
  
),


resiaddress_ods_dim_cust_account_agg as (

    select * from {{ ref('MISSING_FRANCHISE_CUST_ACCOUNT') }}
)


SELECT DISTINCT 
        dcag.wml_id,
        dcag.last_mas_no as customer_unique_no,
        CASE WHEN IFNULL(ltrim(rtrim(COALESCE(case when cx.WASTE_STREAM_CD = '' then null end,cx.ENT_MATRL_STRM_CD,dr.MATERIAL_CATEGORY,art.WSTSTR))),'') IN ('ORG','ORGN','15','ORGANIC') THEN 'ORGANIC'
             WHEN IFNULL(ltrim(rtrim(COALESCE(case when cx.WASTE_STREAM_CD = '' then null end,cx.ENT_MATRL_STRM_CD,dr.MATERIAL_CATEGORY,art.WSTSTR))),'') IN ('RCY','RCYL','RSSY','16','RECYCLABLE','SSRY','RECY','RBN','RECM','RECYM') THEN 'RECYCLABLE'
             WHEN IFNULL(ltrim(rtrim(COALESCE(case when cx.WASTE_STREAM_CD = '' then null end,cx.ENT_MATRL_STRM_CD,dr.MATERIAL_CATEGORY,art.WSTSTR))),'') IN ('GRNW','GREN','GREE','GRSS','17','YARD WASTE ORGANIC','ORGANIC YARD WASTE','YWAS','GWYM') THEN 'YARD WASTE ORGANIC'
             WHEN IFNULL(ltrim(rtrim(COALESCE(case when cx.WASTE_STREAM_CD = '' then null end,cx.ENT_MATRL_STRM_CD,dr.MATERIAL_CATEGORY,art.WSTSTR))),'') IN ('MSW') THEN 'MSW'
             WHEN IFNULL(ltrim(rtrim(COALESCE(case when cx.WASTE_STREAM_CD = '' then null end,cx.ENT_MATRL_STRM_CD,dr.MATERIAL_CATEGORY,art.WSTSTR))),'') IN ('BULK','BULKY') THEN 'BULK'
        ELSE '' END AS WASTE_TYPE_DESC,
        MAS_SRVC_CD as SVCODE,
        LINE_ITEM_NUM as SVCUNQ,
        --art.SVROUTNUMB,
        --tps.UNIQUEID AS HAULING_SITE,
        COALESCE(cx.MAS_SVC_CD_DESC,cx.ENTPRS_EQPMNT_DESCR) AS COLLECT_INFO,
        IFNULL(sday.service_days,'') AS service_days,
        dcag.COMPANY as compny,
        dcag.CUSTOMER_NO as customer_,
        dcag.LIBRARY as library,
        IFNULL(gz.lob,'') AS LOB,
        --gz.zone_id,
        --pz.zone_layer_name,
        IFNULL(LOB_NAME,'') AS LOB_NAME,
        dcag.dim_address_key,
        dcag.DIM_BASE_ADDR_KEY

FROM
resiaddress_ods_dim_cust_account_agg dcag 
JOIN (
        SELECT WML_ID,ZONE_ID,LONGITUDE,LATITUDE FROM RESICONTRACT_ODS_PDA_CORELOGIC
        QUALIFY ROW_NUMBER() OVER(PARTITION BY WML_ID ORDER BY WML_ID) = 1
     ) pc on pc.wml_id = dcag.wml_id
LEFT JOIN PRESENTATION_COMMON_DIM_CUST_AGRMT_VW  agmt ON TRY_TO_NUMBER(agmt.CUST_AGRMT_UNIQUE_NUM) = dcag.last_mas_no
LEFT JOIN datamart_data_services_cust_agrmt bx ON agmt.CUST_AGRMT_UNIQUE_NUM = bx.CUST_AGRMT_UNIQUE_NUM
LEFT JOIN datamart_data_services_cust_agrmt_srvc_line_item cx ON cx.CUST_AGRMT_UNIQUE_NUM = agmt.CUST_AGRMT_UNIQUE_NUM
LEFT JOIN MAS_ODS_ARTSERVC art ON art.compny = agmt.mas_company_cd 
                                        AND art.customer_ = agmt.mas_cust_num 
			                            AND art.library =agmt.mas_library_name 
                                        AND CURRENT_DATE() BETWEEN art.SVSTRDATE AND art.SVENDDATE
                                        AND art.SVCODE = cx.MAS_SRVC_CD AND art.SVCUNQ = cx.LINE_ITEM_NUM
/*
LEFT JOIN datamart_data_services_cust_agrmt bx ON agmt.CUST_AGRMT_UNIQUE_NUM = bx.CUST_AGRMT_UNIQUE_NUM
LEFT JOIN datamart_data_services_cust_agrmt_srvc_line_item cx ON cx.CUST_AGRMT_UNIQUE_NUM = agmt.CUST_AGRMT_UNIQUE_NUM
          AND art.SVCODE = cx.MAS_SRVC_CD AND art.SVCUNQ = cx.LINE_ITEM_NUM
          AND coalesce(cx.ENT_SRVC_SUB_CTGRY_CD,cx.WASTE_STREAM_CD) IS NOT NULL 
*/
LEFT JOIN
 	(
		SELECT * FROM OCS_ODS_TN_SITE_COMPANY WHERE  IFNULL(CDC_OPERATION,'') <> 'DELETE'
	) tn
 	ON tn.LIBRARY = art.library AND tn.COMPANY = art.compny 
 LEFT JOIN OCS_ODS_TP_SITE tps
 	ON tn.FK_SITE = tps.PKEY        
LEFT JOIN datamart_generic_dim_fac fac ON fac.DIM_FAC_KEY = tps.UNIQUEID
LEFT JOIN datamart_generic_dim_haul_site_route hsr ON art.SVROUTNUMB = hsr.route_num AND fac.DIM_FAC_KEY = hsr.dim_org_site_key
LEFT JOIN reference_ods_st_sublob_material_config dr ON hsr.dim_collect_sub_lob_key = dr.sub_lob_cd --AND LOB_NAME = 'RESIDENTIAL'
LEFT JOIN resiaddress_ods_parcel_service_day_vw sday on sday.wml_id = dcag.wml_id
LEFT JOIN RESIADDRESS_ODS_PARCEL_ZONE pz on pz.wml_id = dcag.wml_id 
LEFT JOIN RESICONTRACT_ODS_GEO_ZONE gz on gz.FAC_IDU = tps.UNIQUEID and pz.zone_id = gz.zone_id
where dcag.last_mas_no <> '0'
AND COALESCE(case when cx.WASTE_STREAM_CD = '' then null end,cx.ENT_MATRL_STRM_CD,dr.MATERIAL_CATEGORY,art.WSTSTR) <> ''
