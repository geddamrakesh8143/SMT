{{
    config(
        materialized='table'
    )
}}

with resiaddress_ods_fct_aev3_st_all_cust_agg_postprocess_v1 as (

    select * from {{ ref('fct_aev3_st_all_cust_agg_postprocess_v1') }}
  
)

SELECT a.ADDRESS,
	a.ADDRESS_NUMBER,
	a.STREET_NAME_PRE_DIRECTIONAL ,
	a.STREET_NAME ,
	a.STREET_NAME_POST_TYPE ,
	a.OCCUPANCY_TYPE ,
	a.OCCUPANCY_IDENTIFIER ,
	a.CITY,
	a.STATE_NAME,
	a.ZIP_CODE,
	a.SERVICE_LON,
	a.SERVICE_LAT,
	a.ZONE_ID,
	a.LOB,
	a.SUMMARY,
	a.RESIDENTIAL_DELIVERY_CD,
	a.DELIVERY_POINT_VALIDATION_CD,
	a.USPS_ACTIVE,
    a.CONFIDENCE_FLAG,
    a.WML_ID,
    a.PRICE_GROUPING,
    a.LAST_MAS_NO,
    a.AGRMT_STATUS_CD,
    a.DIM_PRICING_CUST_CLASS_KEY,
    a.SERVICE_DAYS,
    a.ZONE_LAYER_NAME,
    a.PDA_TYPE_DESC,
    a.ROUTE_EXECUTION_DATE,
	a.ROUTE_TYPE,
	a.media_url,
	a.arm_lift_datetime,
	a.OCS_ROUTE_MATERIAL,
    a.Account_Cancel_date, 
    a.Account_Create_date,
    a.PARCEL_BUSINESS,
    a.DIM_ADDRESS_KEY,
    a.DIM_BASE_ADDR_KEY,
    a.HASH_KEY,
    a.LOB_NM
FROM resiaddress_ods_fct_aev3_st_all_cust_agg_postprocess_v1 a where a.pda_type_desc like '%Active%'
--remove duplicates based on address fields
QUALIFY ROW_NUMBER() OVER(PARTITION BY HASH_KEY,ZONE_ID,LAST_MAS_NO ORDER BY pda_type_desc desc,wml_id) =1
UNION ALL
SELECT a.ADDRESS,
	a.ADDRESS_NUMBER,
	a.STREET_NAME_PRE_DIRECTIONAL ,
	a.STREET_NAME ,
	a.STREET_NAME_POST_TYPE ,
	a.OCCUPANCY_TYPE ,
	a.OCCUPANCY_IDENTIFIER ,
	a.CITY,
	a.STATE_NAME,
	a.ZIP_CODE,
	a.SERVICE_LON,
	a.SERVICE_LAT,
	a.ZONE_ID,
	a.LOB,
	a.SUMMARY,
	a.RESIDENTIAL_DELIVERY_CD,
	a.DELIVERY_POINT_VALIDATION_CD,
	a.USPS_ACTIVE,
    a.CONFIDENCE_FLAG,
    a.WML_ID,
    a.PRICE_GROUPING,
    a.LAST_MAS_NO,
    a.AGRMT_STATUS_CD,
    a.DIM_PRICING_CUST_CLASS_KEY,
    a.SERVICE_DAYS,
    a.ZONE_LAYER_NAME,
    a.PDA_TYPE_DESC,
    a.ROUTE_EXECUTION_DATE,
	a.ROUTE_TYPE,
	a.media_url,
	a.arm_lift_datetime,
	a.OCS_ROUTE_MATERIAL,
    a.Account_Cancel_date, 
    a.Account_Create_date,
    a.PARCEL_BUSINESS,
    a.DIM_ADDRESS_KEY,
    a.DIM_BASE_ADDR_KEY,
    a.HASH_KEY,
    a.LOB_NM
FROM resiaddress_ods_fct_aev3_st_all_cust_agg_postprocess_v1 a where a.pda_type_desc like '%Suspect%'
AND a.HASH_KEY NOT IN (SELECT distinct HASH_KEY FROM resiaddress_ods_fct_aev3_st_all_cust_agg_postprocess_v1 a where a.pda_type_desc like '%Active%')
QUALIFY ROW_NUMBER() OVER(PARTITION BY HASH_KEY,ZONE_ID,LAST_MAS_NO ORDER BY pda_type_desc,wml_id ) =1