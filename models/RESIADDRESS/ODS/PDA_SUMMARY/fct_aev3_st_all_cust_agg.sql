{{
    config(
        materialized='table'
    )
}}

with resiaddress_ods_fct_aev3_st_non_serviced_cust_agg as (

    select * from {{ ref('fct_aev3_st_non_serviced_cust_agg') }}
  
),

resiaddress_ods_fct_aev3_st_serviced_cust_agg as (

    select * from {{ ref('fct_aev3_st_serviced_cust_agg') }}
  
),

resicontract_ods_geo_zone as (

    select * from {{ source('resicontract_ods', 'geo_zone') }}
) ,

RESIADDRESS_ODS_PARCEL_ZONE as (

    select * from {{ source('resiaddress_ods', 'parcel_zone') }}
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
    a.LOB_NM,
    REPLACE(HASH(CONCAT(ifnull(a.ADDRESS_NUMBER,''),ifnull(a.STREET_NAME_PRE_DIRECTIONAL,''),ifnull(a.STREET_NAME,''),ifnull(a.STREET_NAME_POST_TYPE,''),ifnull(a.OCCUPANCY_IDENTIFIER,''),ifnull(a.CITY,''),ifnull(a.STATE_NAME,''))),'-','N') as HASH_KEY
FROM
(
SELECT 
    ADDRESS,
	ADDRESS_NUMBER,
	STREET_NAME_PRE_DIRECTIONAL ,
	STREET_NAME ,
	STREET_NAME_POST_TYPE ,
	OCCUPANCY_TYPE ,
	OCCUPANCY_IDENTIFIER ,
	CITY,
	STATE_NAME,
	ZIP_CODE,
	SERVICE_LON,
	SERVICE_LAT,
	case when a.ZONE_ID <> '' then a.ZONE_ID ELSE pz.ZONE_ID END as ZONE_ID,
	LOB,
	SUMMARY,
	RESIDENTIAL_DELIVERY_CD,
	DELIVERY_POINT_VALIDATION_CD,
	USPS_ACTIVE,
    CONFIDENCE_FLAG,
    a.WML_ID,
    PRICE_GROUPING,
    LAST_MAS_NO,
    AGRMT_STATUS_CD,
    DIM_PRICING_CUST_CLASS_KEY,
    SERVICE_DAYS,
    case when a.ZONE_LAYER_NAME <> '' then a.ZONE_LAYER_NAME ELSE pz.ZONE_LAYER_NAME END as ZONE_LAYER_NAME,
    PDA_TYPE_DESC,
    ROUTE_EXECUTION_DATE,
	ROUTE_TYPE,
	media_url,
	arm_lift_datetime,
	OCS_ROUTE_MATERIAL,
    Account_Cancel_date, 
    Account_Create_date,
    PARCEL_BUSINESS,
    DIM_ADDRESS_KEY,
    DIM_BASE_ADDR_KEY,
    LOB_NM
FROM RESIADDRESS_ODS_fct_aev3_st_serviced_cust_agg a
LEFT JOIN RESIADDRESS_ODS_PARCEL_ZONE pz on pz.wml_id = a.wml_id and case when ifnull(a.zone_id,'') <>'' then pz.zone_id = a.zone_id else 1=1 end
UNION ALL
SELECT 
    ADDRESS,
	ADDRESS_NUMBER,
	STREET_NAME_PRE_DIRECTIONAL ,
	STREET_NAME ,
	STREET_NAME_POST_TYPE ,
	OCCUPANCY_TYPE ,
	OCCUPANCY_IDENTIFIER ,
	CITY,
	STATE_NAME,
	ZIP_CODE,
	SERVICE_LON,
	SERVICE_LAT,
	ZONE_ID,
	LOB,
	SUMMARY,
	RESIDENTIAL_DELIVERY_CD,
	DELIVERY_POINT_VALIDATION_CD,
	USPS_ACTIVE,
    CONFIDENCE_FLAG,
    WML_ID,
    PRICE_GROUPING,
    LAST_MAS_NO,
    AGRMT_STATUS_CD,
    DIM_PRICING_CUST_CLASS_KEY,
    SERVICE_DAYS,
    ZONE_LAYER_NAME,
    PDA_TYPE_DESC,
    ROUTE_EXECUTION_DATE,
	ROUTE_TYPE,
	media_url,
	arm_lift_datetime,
	OCS_ROUTE_MATERIAL,
    Account_Cancel_date, 
    Account_Create_date,
    PARCEL_BUSINESS,
    DIM_ADDRESS_KEY,
    DIM_BASE_ADDR_KEY,
    LOB_NM
FROM
(
SELECT 
    ADDRESS,
	ADDRESS_NUMBER,
	STREET_NAME_PRE_DIRECTIONAL ,
	STREET_NAME ,
	STREET_NAME_POST_TYPE ,
	OCCUPANCY_TYPE ,
	OCCUPANCY_IDENTIFIER ,
	CITY,
	STATE_NAME,
	ZIP_CODE,
	SERVICE_LON,
	SERVICE_LAT,
	case when a.ZONE_ID <> '' then a.ZONE_ID ELSE pz.ZONE_ID END as ZONE_ID,
	LOB,
	SUMMARY,
	RESIDENTIAL_DELIVERY_CD,
	DELIVERY_POINT_VALIDATION_CD,
	USPS_ACTIVE,
    CONFIDENCE_FLAG,
    a.WML_ID,
    PRICE_GROUPING,
    LAST_MAS_NO,
    AGRMT_STATUS_CD,
    DIM_PRICING_CUST_CLASS_KEY,
    SERVICE_DAYS,
    case when a.ZONE_LAYER_NAME <> '' then a.ZONE_LAYER_NAME ELSE pz.ZONE_LAYER_NAME END as ZONE_LAYER_NAME,
    PDA_TYPE_DESC,
    ROUTE_EXECUTION_DATE,
	ROUTE_TYPE,
	media_url,
	arm_lift_datetime,
	OCS_ROUTE_MATERIAL,
    Account_Cancel_date, 
    Account_Create_date,
    PARCEL_BUSINESS,
    DIM_ADDRESS_KEY,
    DIM_BASE_ADDR_KEY,
    LOB_NM
FROM RESIADDRESS_ODS_fct_aev3_st_non_serviced_cust_agg a
LEFT JOIN RESIADDRESS_ODS_PARCEL_ZONE pz on pz.wml_id = a.wml_id and case when ifnull(a.zone_id,'') <>'' then pz.zone_id = a.zone_id else 1=1 end
)
 --where ZONE_ID IN (SELECT GIS_ID FROM resicontract_ods_geo_zone where FAC_IDU in (select distinct sitenumber from resiaddress_ods_srm_enabled_sites)) 
 ) a

