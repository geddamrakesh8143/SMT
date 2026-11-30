-- Final agg table for PDA process
{{
    config(
        materialized='incremental',
        unique_key='PRIMARY_KEY',
        incremental_strategy='delete+insert',
        pre_hook= "
                    DELETE FROM {{ source('resiaddress_ods', 'fct_pda_summary_agg_v2') }}
                    WHERE PRIMARY_KEY NOT IN 
                    (
                        SELECT DISTINCT PRIMARY_KEY FROM 
                        {{ source('resiaddress_ods', 'fct_pda_summary_agg_v2_preprocess_v1') }}
                    )
                  "
    )
}}

with resiaddress_ods_fct_pda_summary_agg_v2_preprocess as (

    select * from {{ ref('fct_pda_summary_agg_v2_preprocess_v1') }}
 
),

resiaddress_ods_fct_pda_summary_agg_v2 as 
(
    select * from {{ source('resiaddress_ods', 'fct_pda_summary_agg_v2') }}
)

 SELECT PRIMARY_KEY,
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
        CUSTOMER_UNIQUE_NO::STRING AS LAST_MAS_NO,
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
        LOB_NM::STRING as LOB_NM,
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
FROM 
(
SELECT PRIMARY_KEY,
       ADDRESS,
       ADDRESS_NUMBER,
       STREET_NAME_PRE_DIRECTIONAL,
       STREET_NAME,
       STREET_NAME_POST_TYPE,
       OCCUPANCY_TYPE,
       OCCUPANCY_IDENTIFIER,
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
       WML_ID,
       PRICE_GROUPING,
       CUSTOMER_UNIQUE_NO,
       AGRMT_STATUS_CD,
       DIM_PRICING_CUST_CLASS_KEY,
       SERVICE_DAYS,
       ZONE_LAYER_NAME,
       PDA_TYPE_DESC,
       Engine_Processed,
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
       source,
       APN1,
       APN2,
       LAND_USE_CODE,
       PROP_IND,
       OWNER,
       FIRSTNAME,
       LASTNAME,
       CITYBILL_DELTA_IND,
       LOB_NM,
       CB_FIRST_NAME,
	   CB_LAST_NAME,
	   CB_EMAIL,
	   CB_PHONE,
       CB_MSW_SEQ,
       CB_SSRY_SEQ,
       CB_YWAS_SEQ,
       CB_BULK_SEQ,
       OPEN_MRKT_NOT_SERVICED_FLG
FROM resiaddress_ods_fct_pda_summary_agg_v2_preprocess 
)
where PRIMARY_KEY NOT IN (select distinct PRIMARY_KEY from  resiaddress_ods_fct_pda_summary_agg_v2)