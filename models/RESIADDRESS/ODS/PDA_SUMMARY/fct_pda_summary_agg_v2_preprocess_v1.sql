-- Final agg table for PDA process
{{
    config(
        materialized='table'
    )
}}

with resiaddress_ods_fct_pda_summary_agg_v2_preprocess as (

    select * from {{ ref('fct_pda_summary_agg_v2_preprocess') }}
 
),
 
 RESICONTRACT_ODS_PDA_CORELOGIC as (

    select * from {{ source('resicontract_ods', 'pda_corelogic') }}
 
),
 RESIADDRESS_ODS_PARCEL_ZONE as (

--    select * from {{ ref('ODS_PARCEL_ZONE') }}
select * from {{ source('resiaddress_ods', 'parcel_zone') }}
 
)

 SELECT REPLACE(HASH(
                Concat(
                            lower(ADDRESS),lower(ADDRESS_NUMBER),lower(STREET_NAME_PRE_DIRECTIONAL),lower(STREET_NAME),
                            lower(STREET_NAME_POST_TYPE),lower(OCCUPANCY_TYPE),lower(OCCUPANCY_IDENTIFIER),lower(CITY),
                            lower(STATE_NAME),lower(ZIP_CODE),lower(SERVICE_LON),lower(SERVICE_LAT),lower(ZONE_ID),
                            lower(LOB),lower(SUMMARY),lower(RESIDENTIAL_DELIVERY_CD),lower(DELIVERY_POINT_VALIDATION_CD),
                            lower(USPS_ACTIVE),lower(WML_ID),lower(PRICE_GROUPING),lower(CUSTOMER_UNIQUE_NO),
                            lower(AGRMT_STATUS_CD),lower(DIM_PRICING_CUST_CLASS_KEY),lower(SERVICE_DAYS),lower(ZONE_LAYER_NAME),
                            lower(PDA_TYPE_DESC),lower(Engine_Processed),lower(ROUTE_EXECUTION_DATE),lower(ROUTE_TYPE),
                            lower(media_url),lower(arm_lift_datetime),lower(OCS_ROUTE_MATERIAL),lower(Account_Cancel_date),
                            lower(Account_Create_date),lower(PARCEL_BUSINESS),lower(DIM_ADDRESS_KEY),lower(DIM_BASE_ADDR_KEY),lower(source),lower(APN1),lower(APN2),
                            lower(LAND_USE_CODE),lower(PROP_IND),lower(OWNER),lower(FIRSTNAME),lower(LASTNAME),lower(CITYBILL_DELTA_IND),
							lower(CB_FIRST_NAME),lower(CB_LAST_NAME),lower(CB_EMAIL),lower(CB_PHONE),
                            lower(CB_MSW_SEQ),lower(CB_SSRY_SEQ),lower(CB_YWAS_SEQ),lower(CB_BULK_SEQ),lower(OPEN_MRKT_NOT_SERVICED_FLG)
                        )
             ),'-','N') AS PRIMARY_KEY,
        ADDRESS::STRING AS ADDRESS,
        ADDRESS_NUMBER::STRING AS ADDRESS_NUMBER,
        STREET_NAME_PRE_DIRECTIONAL::STRING AS STREET_NAME_PRE_DIRECTIONAL,
        STREET_NAME::STRING AS STREET_NAME,
        STREET_NAME_POST_TYPE::STRING AS STREET_NAME_POST_TYPE,
        OCCUPANCY_TYPE::STRING AS OCCUPANCY_TYPE,
        OCCUPANCY_IDENTIFIER::STRING AS OCCUPANCY_IDENTIFIER,
        CITY::STRING AS CITY,
        STATE_NAME::STRING AS STATE_NAME,
        ZIP_CODE::STRING AS ZIP_CODE,
        SERVICE_LON::STRING AS SERVICE_LON,
        SERVICE_LAT::STRING AS SERVICE_LAT,
        ZONE_ID::STRING AS ZONE_ID, 
        LOB::STRING AS LOB,
        SUMMARY::STRING AS SUMMARY,
        RESIDENTIAL_DELIVERY_CD::STRING AS RESIDENTIAL_DELIVERY_CD,
        DELIVERY_POINT_VALIDATION_CD::STRING AS DELIVERY_POINT_VALIDATION_CD,
        USPS_ACTIVE::STRING AS USPS_ACTIVE,
        WML_ID::STRING AS WML_ID,
        PRICE_GROUPING::STRING AS PRICE_GROUPING,
        CUSTOMER_UNIQUE_NO::STRING AS CUSTOMER_UNIQUE_NO,
        AGRMT_STATUS_CD::STRING AS AGRMT_STATUS_CD,
        DIM_PRICING_CUST_CLASS_KEY::STRING AS DIM_PRICING_CUST_CLASS_KEY,
        SERVICE_DAYS::STRING AS SERVICE_DAYS,
        ZONE_LAYER_NAME::STRING AS ZONE_LAYER_NAME,
        PDA_TYPE_DESC::STRING AS PDA_TYPE_DESC,
        Engine_Processed::STRING AS Engine_Processed,
        ROUTE_EXECUTION_DATE::STRING AS ROUTE_EXECUTION_DATE,
        ROUTE_TYPE::STRING AS ROUTE_TYPE,
        media_url::STRING AS media_url,
        arm_lift_datetime::STRING AS arm_lift_datetime,
        OCS_ROUTE_MATERIAL::STRING AS OCS_ROUTE_MATERIAL,
        Account_Cancel_date::STRING AS Account_Cancel_date,
        Account_Create_date::STRING AS Account_Create_date,
        PARCEL_BUSINESS::STRING AS PARCEL_BUSINESS,
        DIM_ADDRESS_KEY::STRING AS DIM_ADDRESS_KEY,
        DIM_BASE_ADDR_KEY::STRING AS DIM_BASE_ADDR_KEY,
        source::STRING AS source,
        APN1::STRING AS APN1,
        APN2::STRING AS APN2,
        LAND_USE_CODE::STRING AS LAND_USE_CODE,
        PROP_IND::STRING AS PROP_IND,
        OWNER::STRING AS OWNER,
        FIRSTNAME::STRING AS FIRSTNAME,
        LASTNAME::STRING AS LASTNAME,
        CITYBILL_DELTA_IND::STRING AS CITYBILL_DELTA_IND,
        LOB_NM::STRING AS LOB_NM,
		CB_FIRST_NAME::STRING as CB_FIRST_NAME,
	    CB_LAST_NAME::STRING as CB_LAST_NAME,
	    CB_EMAIL::STRING as CB_EMAIL,
	    CB_PHONE::STRING as CB_PHONE,
        CB_MSW_SEQ::STRING as CB_MSW_SEQ,
        CB_SSRY_SEQ::STRING as CB_SSRY_SEQ,
        CB_YWAS_SEQ::STRING as CB_YWAS_SEQ,
        CB_BULK_SEQ::STRING as CB_BULK_SEQ,
        OPEN_MRKT_NOT_SERVICED_FLG::STRING as OPEN_MRKT_NOT_SERVICED_FLG,
        CURRENT_TIMESTAMP() AS CREATE_DTM,
        CURRENT_TIMESTAMP() AS UPDATE_DTM
FROM (
 SELECT DISTINCT       
      IFNULL(amc.ADDRESS::string,'') AS ADDRESS,
	  IFNULL(amc.ADDRESS_NUMBER::string,'') AS ADDRESS_NUMBER,
	  IFNULL(amc.STREET_NAME_PRE_DIRECTIONAL::string,'') AS STREET_NAME_PRE_DIRECTIONAL ,
	  IFNULL(amc.STREET_NAME::string,'') AS STREET_NAME,
	  IFNULL(amc.STREET_NAME_POST_TYPE::string,'') AS STREET_NAME_POST_TYPE,
	  IFNULL(amc.OCCUPANCY_TYPE::string,'') AS OCCUPANCY_TYPE,
	  IFNULL(amc.OCCUPANCY_IDENTIFIER::string,'') AS OCCUPANCY_IDENTIFIER,
	  IFNULL(amc.CITY::string,'') AS CITY,
	  IFNULL(amc.STATE_NAME::string,'') AS STATE_NAME,
	  IFNULL(amc.ZIP_CODE::string,'') AS ZIP_CODE,
	  IFNULL(amc.SERVICE_LON::string,'') AS SERVICE_LON,
	  IFNULL(amc.SERVICE_LAT::string,'') AS SERVICE_LAT,
	  IFNULL(amc.ZONE_ID::string,'')  AS ZONE_ID,
	  IFNULL(amc.LOB::string,'') AS LOB,
	  IFNULL(amc.SUMMARY::string,'') AS SUMMARY,
	  IFNULL(amc.RESIDENTIAL_DELIVERY_CD::string,'') AS RESIDENTIAL_DELIVERY_CD,
	  IFNULL(amc.DELIVERY_POINT_VALIDATION_CD::string,'') AS DELIVERY_POINT_VALIDATION_CD,
	  IFNULL(amc.USPS_ACTIVE::string,'') AS USPS_ACTIVE,
      IFNULL(amc.WML_ID::string,'') AS WML_ID,
      IFNULL(amc.PRICE_GROUPING::string,'') AS PRICE_GROUPING,
      IFNULL(amc.LAST_MAS_NO::string,'0') AS CUSTOMER_UNIQUE_NO,
      IFNULL(amc.AGRMT_STATUS_CD::string,'') AS AGRMT_STATUS_CD,
      IFNULL(amc.DIM_PRICING_CUST_CLASS_KEY::string,'') AS DIM_PRICING_CUST_CLASS_KEY,
      IFNULL(amc.SERVICE_DAYS::string,'') AS SERVICE_DAYS,
      IFNULL(amc.ZONE_LAYER_NAME::string,'') AS ZONE_LAYER_NAME,
      --amc.PDA_TYPE_DESC,
      /*per grant request for CITY_BILL 09/06/2023*/
      CASE WHEN amc.source = 'CITY_BILL' AND amc.PDA_TYPE_DESC = 'Suspect' THEN 'Active Serviced not Routed'
           WHEN amc.source = 'CITY_BILL' AND amc.PDA_TYPE_DESC = 'Suspect Not Serviced' THEN 'Active Not Serviced Not Routed'
      ELSE amc.PDA_TYPE_DESC END as PDA_TYPE_DESC,
      IFNULL(Engine_Processed::string,'') AS Engine_Processed,
      IFNULL(amc.ROUTE_EXECUTION_DATE::string,'') AS ROUTE_EXECUTION_DATE,
	  IFNULL(amc.ROUTE_TYPE::string,'') AS ROUTE_TYPE,
	  IFNULL(amc.media_url::string,'') AS media_url,
	  IFNULL(amc.arm_lift_datetime::string,'') AS arm_lift_datetime,
	  IFNULL(amc.OCS_ROUTE_MATERIAL::string,'') AS OCS_ROUTE_MATERIAL,
      IFNULL(amc.Account_Cancel_date::string,'') AS Account_Cancel_date, 
      IFNULL(amc.Account_Create_date::string,'') AS Account_Create_date,
      IFNULL(amc.PARCEL_BUSINESS::string,'') AS PARCEL_BUSINESS,
      IFNULL(amc.DIM_ADDRESS_KEY::STRING,'') AS DIM_ADDRESS_KEY,
      IFNULL(amc.DIM_BASE_ADDR_KEY::STRING,'') AS DIM_BASE_ADDR_KEY,
      IFNULL(amc.source::string,'') AS source, 
      IFNULL(pc.APN1::string,'') AS APN1,
      IFNULL(pc.APN2::string,'') AS APN2,
      IFNULL(pc.LAND_USE_CODE::string,'-2') AS LAND_USE_CODE,
      IFNULL(pc.PROP_IND::string,'0') AS PROP_IND,
      IFNULL(pc.OWNER::string,'') AS OWNER,
      IFNULL(pc.FIRSTNAME::string,'') AS FIRSTNAME,
      IFNULL(pc.LASTNAME::string,'') AS LASTNAME,
      IFNULL(amc.citybill_delta_ind,'') AS CITYBILL_DELTA_IND,
      IFNULL(amc.LOB_NM,'') as LOB_NM,
	  IFNULL(pc.CB_FIRST_NAME,'') as CB_FIRST_NAME,
	  IFNULL(pc.CB_LAST_NAME,'') as CB_LAST_NAME,
	  IFNULL(pc.CB_EMAIL,'') as CB_EMAIL,
	  IFNULL(pc.CB_PHONE,'') as CB_PHONE,
	  IFNULL(pc.CB_MSW_SEQ,'') as CB_MSW_SEQ,
	  IFNULL(pc.CB_SSRY_SEQ,'') as CB_SSRY_SEQ,
	  IFNULL(pc.CB_YWAS_SEQ,'') as CB_YWAS_SEQ,
	  IFNULL(pc.CB_BULK_SEQ,'') as CB_BULK_SEQ,
      IFNULL(pz.OPEN_MRKT_NOT_SERVICED_FLG,'false') as OPEN_MRKT_NOT_SERVICED_FLG                
FROM 
    (
SELECT 
    a.ADDRESS,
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
    a.WML_ID,
    a.PRICE_GROUPING,
    a.CUSTOMER_UNIQUE_NO AS LAST_MAS_NO,
    a.AGRMT_STATUS_CD,
    a.DIM_PRICING_CUST_CLASS_KEY,
    a.SERVICE_DAYS,
    a.ZONE_LAYER_NAME,
    a.PDA_TYPE_DESC,
    a.Engine_Processed,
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
    a.source,
    a.citybill_delta_ind,
    a.HASH_KEY,
    a.LOB_NM
FROM resiaddress_ods_fct_pda_summary_agg_v2_preprocess a where a.pda_type_desc like '%Active%'
QUALIFY ROW_NUMBER() OVER(PARTITION BY HASH_KEY,ZONE_ID,a.CUSTOMER_UNIQUE_NO ORDER BY PDA_TYPE_DESC DESC,wml_id) = 1
UNION ALL 
SELECT 
    a.ADDRESS,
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
    a.WML_ID,
    a.PRICE_GROUPING,
    a.CUSTOMER_UNIQUE_NO AS LAST_MAS_NO,
    a.AGRMT_STATUS_CD,
    a.DIM_PRICING_CUST_CLASS_KEY,
    a.SERVICE_DAYS,
    a.ZONE_LAYER_NAME,
    a.PDA_TYPE_DESC,
    a.Engine_Processed,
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
    a.source,
    a.citybill_delta_ind,
    a.HASH_KEY,
    a.LOB_NM
FROM resiaddress_ods_fct_pda_summary_agg_v2_preprocess a where a.pda_type_desc ilike '%Suspect%' 
and a.HASH_KEY not in (select distinct hash_key from resiaddress_ods_fct_pda_summary_agg_v2_preprocess where pda_type_desc ilike '%Active%' )
QUALIFY ROW_NUMBER() OVER(PARTITION BY HASH_KEY,ZONE_ID,a.CUSTOMER_UNIQUE_NO ORDER BY PDA_TYPE_DESC,wml_id) = 1
    
    ) amc
JOIN RESICONTRACT_ODS_PDA_CORELOGIC pc on pc.wml_id = amc.wml_id
LEFT JOIN RESIADDRESS_ODS_PARCEL_ZONE pz on pz.wml_id = amc.wml_id and pz.zone_id = amc.zone_id 
    and CASE WHEN pz.zone_layer_name in ('PRICING_OMR','SOS_OMR','SOS_OTHER') Then 'OPEN MARKET' else pz.zone_layer_name end = amc.zone_layer_name 
    and pz.address_source_name = amc.source
) xy WHERE IFNULL(ADDRESS_NUMBER,'') <> ''