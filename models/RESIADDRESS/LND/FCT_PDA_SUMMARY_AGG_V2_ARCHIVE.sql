
{{
    config(
        materialized='incremental',
        unique_key='PRIMARY_KEY',
        incremental_strategy='append',
        post_hook=[
            "
            UPDATE {{ source('resiaddress_lnd', 'FCT_PDA_SUMMARY_AGG_V2_ARCHIVE') }} t1
            SET t1.IS_ACTIVE = 'N',
                t1.END_DATE = (select CURR_TIME from {{ source('resiaddress_stg', 'current_timestamp_table') }} )
            WHERE t1.PRIMARY_KEY NOT IN (
                SELECT DISTINCT PRIMARY_KEY 
                FROM {{ source('resiaddress_ods', 'fct_pda_summary_agg_v2') }}
            )
            AND t1.IS_ACTIVE = 'Y'
            "
        ]
    )
}}

WITH audit_load_dtm AS (
    select CURR_TIME from {{ source('resiaddress_stg', 'current_timestamp_table') }}
),

main_pda_data AS (
    SELECT *
    FROM {{ source('resiaddress_ods', 'fct_pda_summary_agg_v2') }}
),

pda_archive_latest_timestamp AS (
    SELECT 
        PRIMARY_KEY,
        MAX(START_DATE) AS START_DATE
    FROM {{ source('resiaddress_lnd', 'FCT_PDA_SUMMARY_AGG_V2_ARCHIVE') }}
    GROUP BY PRIMARY_KEY
),

pda_archive_records AS (
    SELECT t1.*
    FROM {{ source('resiaddress_lnd', 'FCT_PDA_SUMMARY_AGG_V2_ARCHIVE') }} t1
    INNER JOIN pda_archive_latest_timestamp t2
        ON t1.PRIMARY_KEY = t2.PRIMARY_KEY
       AND t1.START_DATE = t2.START_DATE
),

newly_records AS (
    SELECT
        'Y' AS IS_ACTIVE,
        (SELECT curr_time FROM audit_load_dtm) AS START_DATE,
        TO_TIMESTAMP('9999-01-01') AS END_DATE,
        t1.PRIMARY_KEY ,t1.ADDRESS ,t1.ADDRESS_NUMBER ,
    t1.STREET_NAME_PRE_DIRECTIONAL ,t1.STREET_NAME ,t1.STREET_NAME_POST_TYPE ,t1.OCCUPANCY_TYPE ,t1.OCCUPANCY_IDENTIFIER ,t1.CITY ,
    t1.STATE_NAME ,t1.ZIP_CODE ,t1.SERVICE_LON ,t1.SERVICE_LAT ,t1.ZONE_ID ,t1.LOB ,
    t1.SUMMARY ,t1.RESIDENTIAL_DELIVERY_CD ,t1.DELIVERY_POINT_VALIDATION_CD ,t1.USPS_ACTIVE ,t1.WML_ID ,t1.PRICE_GROUPING ,
    t1.LAST_MAS_NO ,t1.AGRMT_STATUS_CD ,t1.DIM_PRICING_CUST_CLASS_KEY ,t1.SERVICE_DAYS ,t1.ZONE_LAYER_NAME ,t1.PDA_TYPE_DESC ,
    t1.ENGINE_PROCESSED ,t1.ROUTE_EXECUTION_DATE ,t1.ROUTE_TYPE ,t1.MEDIA_URL ,t1.ARM_LIFT_DATETIME ,t1.OCS_ROUTE_MATERIAL ,
    t1.ACCOUNT_CANCEL_DATE ,t1.ACCOUNT_CREATE_DATE ,t1.PARCEL_BUSINESS ,t1.SOURCE ,t1.APN1 ,t1.APN2 ,
    t1.LAND_USE_CODE ,t1.PROP_IND ,t1.OWNER ,t1.FIRSTNAME ,t1.LASTNAME ,t1.CREATE_DTM ,
    t1.UPDATE_DTM ,t1.DIM_ADDRESS_KEY  ,t1.DIM_BASE_ADDR_KEY ,t1.CITYBILL_DELTA_IND ,t1.LOB_NM,
    t1.CB_FIRST_NAME ,t1.CB_LAST_NAME ,t1.CB_EMAIL ,t1.CB_PHONE ,
	t1.CB_MSW_SEQ ,t1.CB_SSRY_SEQ ,t1.CB_YWAS_SEQ ,t1.CB_BULK_SEQ ,
    t1.OPEN_MRKT_NOT_SERVICED_FLG 

    FROM main_pda_data t1
    LEFT JOIN pda_archive_records t2
        ON t1.PRIMARY_KEY = t2.PRIMARY_KEY
    WHERE t2.PRIMARY_KEY IS NULL 
       OR t2.IS_ACTIVE = 'N'
)

SELECT *
FROM newly_records
