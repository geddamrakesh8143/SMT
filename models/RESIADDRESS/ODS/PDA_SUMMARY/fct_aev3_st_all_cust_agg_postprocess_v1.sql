{{
    config(
        materialized='table'
    )
}}

with resiaddress_ods_fct_aev3_st_all_cust_agg as (

    select * from {{ ref('fct_aev3_st_all_cust_agg') }}
  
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
FROM resiaddress_ods_fct_aev3_st_all_cust_agg a where a.pda_type_desc like '%Active%'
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
FROM resiaddress_ods_fct_aev3_st_all_cust_agg a where a.pda_type_desc like '%Suspect%'
AND a.LAST_MAS_NO <> '0'
--added logic as per grant request to have one suspect record per zone
QUALIFY ROW_NUMBER() OVER(PARTITION BY a.DIM_ADDRESS_KEY,a.ZONE_ID ORDER BY a.LAST_MAS_NO desc)=1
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
FROM resiaddress_ods_fct_aev3_st_all_cust_agg a 
left JOIN (select dim_address_key,zone_id from resiaddress_ods_fct_aev3_st_all_cust_agg where pda_type_desc like '%Suspect%'
AND LAST_MAS_NO <> '0') y 
on a.dim_address_key = y.dim_address_key and a.zone_id = y.zone_id
where a.pda_type_desc like '%Suspect%'
AND a.LAST_MAS_NO = '0' and y.dim_address_key is null
--added logic as per grant request to have one suspect record per zone
QUALIFY ROW_NUMBER() OVER(PARTITION BY a.DIM_ADDRESS_KEY,a.ZONE_ID ORDER BY a.LAST_MAS_NO desc)=1