-- depends_on: {{ ref('smarttruck_3e_event_subscription_dbt') }}
{{
    config(
        materialized='incremental',
        incremental_strategy='merge',
        unique_key=['EVENTID', 'ASSOC_BY_SOURCE_SYSTEM'],
        alias='EXTERNAL_EVENT_ASSOCIATION',
        on_schema_change='ignore',
        tags=['SMARTTRUCK_ODS_EVENTS']
    )
}}

WITH src AS (
    SELECT
        CAST(EVENTID AS VARCHAR(50)) AS EVENTID,
        CAST(TRANSACTIONID AS VARCHAR(255)) AS TRANSACTIONID,
        CAST(SOURCE_SYSTEM AS VARCHAR(50)) AS SOURCE_SYSTEM,
        TRY_TO_DATE(NULLIF(EVENT_DATE::VARCHAR, 'Invalid date')) AS EVENT_DATE,
      --  CAST(EVENT_DATE AS DATE) AS EVENT_DATE,
        CAST(ARM_LIFT_DATETIME AS TIMESTAMP_NTZ(9)) AS ARM_LIFT_DATETIME,
        CAST(LATITUDE AS NUMBER(11,8)) AS LATITUDE,
        CAST(LONGITUDE AS NUMBER(11,8)) AS LONGITUDE,
        CAST(PICKUP_DISTANCE AS NUMBER(38,18)) AS PICKUP_DISTANCE,
        CAST(VENDOR_MEDIA_PAGE AS VARCHAR(255)) AS VENDOR_MEDIA_PAGE,
        CAST(VEHICLE_NO AS VARCHAR(50)) AS VEHICLE_NO,
        CAST(VEHICLE_SITE AS VARCHAR(50)) AS VEHICLE_SITE,
        CAST(VEHICLE_LOB AS VARCHAR(50)) AS VEHICLE_LOB,
        CAST(VIN AS VARCHAR(50)) AS VIN,
        CAST(DRIVER_ID AS VARCHAR(50)) AS DRIVER_ID,
        CAST(DRIVER_NAME AS VARCHAR(50)) AS DRIVER_NAME,
        CAST(DRIVER_COMMENTS AS VARCHAR(1000)) AS DRIVER_COMMENTS,
        CAST(MATERIAL_CATEGORY AS VARCHAR(50)) AS MATERIAL_CATEGORY,
        CAST(SCHEDULE_ID AS NUMBER(38,0)) AS SCHEDULE_ID,
        CAST(SCHEDULE_SITE AS VARCHAR(50)) AS SCHEDULE_SITE,
        CAST(SERVICE_CODE AS VARCHAR(50)) AS SERVICE_CODE,
        CAST(COLLECT_INFO AS VARCHAR(50)) AS COLLECT_INFO,
        CAST(CONTAINER_SERIALNO AS NUMBER(38,0)) AS CONTAINER_SERIALNO,
        CAST(SERVICE_UNIQUE_ID AS NUMBER(38,0)) AS SERVICE_UNIQUE_ID,
        CAST(CUSTOMER_NUMBER AS NUMBER(38,0)) AS CUSTOMER_NUMBER,
        CAST(ROUTE_ID AS VARCHAR(50)) AS ROUTE_ID,
        CAST(CUSTOMER_UNIQUE_ID AS NUMBER(38,0)) AS CUSTOMER_UNIQUE_ID,
        CAST(COMPANY_CODE AS VARCHAR(50)) AS COMPANY_CODE,
        CAST(CUSTOMER_SITE AS VARCHAR(50)) AS CUSTOMER_SITE,
        CAST(STATUS AS VARCHAR(50)) AS STATUS,
        CAST(LOB AS VARCHAR(50)) AS LOB,
        CAST(OCS_ROUTE_ID AS VARCHAR(10)) AS OCS_ROUTE_ID,
        CAST(OCS_ROUTE_MATERIAL AS VARCHAR(50)) AS OCS_ROUTE_MATERIAL,
        CAST(CUSTOMER_MATERIAL_CATEGORY AS VARCHAR(50)) AS CUSTOMER_MATERIAL_CATEGORY,
        CAST(CUST_NAME AS VARCHAR(255)) AS CUST_NAME,
        CAST(CUST_ADDR AS VARCHAR(255)) AS CUST_ADDR,
        CAST(ASSOC_BY_SOURCE_SYSTEM AS VARCHAR(10)) AS ASSOC_BY_SOURCE_SYSTEM,
        CAST(PARCEL_ID AS VARCHAR(50)) AS PARCEL_ID,
        CAST(CONFIDENCE_LEVEL AS VARCHAR(50)) AS CONFIDENCE_LEVEL,
        CAST(CONFIDENCE_FLAG AS VARCHAR(50)) AS CONFIDENCE_FLAG,
        CAST(ASSOCIATION_CHANGED AS VARCHAR(10)) AS ASSOCIATION_CHANGED,

        {{ smt_audit_id() }} AS AUDIT_ID,
        CAST(CURRENT_TIMESTAMP() AS TIMESTAMP_NTZ(9)) AS AUDIT_CREATE_DTM,
        CAST(CURRENT_TIMESTAMP() AS TIMESTAMP_NTZ(9)) AS AUDIT_UPDATE_DTM,

        {{ dbt_utils.generate_surrogate_key([
            'EVENTID',
            'TRANSACTIONID',
            'SOURCE_SYSTEM',
            'EVENT_DATE',
            'ARM_LIFT_DATETIME',
            'LATITUDE',
            'LONGITUDE',
            'PICKUP_DISTANCE',
            'VENDOR_MEDIA_PAGE',
            'VEHICLE_NO',
            'VEHICLE_SITE',
            'VEHICLE_LOB',
            'VIN',
            'DRIVER_ID',
            'DRIVER_NAME',
            'DRIVER_COMMENTS',
            'MATERIAL_CATEGORY',
            'SCHEDULE_ID',
            'SCHEDULE_SITE',
            'SERVICE_CODE',
            'COLLECT_INFO',
            'CONTAINER_SERIALNO',
            'SERVICE_UNIQUE_ID',
            'CUSTOMER_NUMBER',
            'ROUTE_ID',
            'CUSTOMER_UNIQUE_ID',
            'COMPANY_CODE',
            'CUSTOMER_SITE',
            'STATUS',
            'LOB',
            'OCS_ROUTE_ID',
            'OCS_ROUTE_MATERIAL',
            'CUSTOMER_MATERIAL_CATEGORY',
            'CUST_NAME',
            'CUST_ADDR',
            'ASSOC_BY_SOURCE_SYSTEM',
            'PARCEL_ID',
            'CONFIDENCE_LEVEL',
            'CONFIDENCE_FLAG',
            'ASSOCIATION_CHANGED'
        ]) }} AS ROW_HASH

    FROM {{ source('3rdeye_stg', 'TEMP_SMT01_EXTERNAL_EVENTS_VW') }}
),

-- Collapse the source to one row per merge key so Snowflake MERGE never sees
-- multiple source rows matching the same target row (error 100090).
-- Keep the most recent event for each key (ARM_LIFT_DATETIME), ROW_HASH tiebreak.
dedup AS (
    SELECT *
    FROM src
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY EVENTID, ASSOC_BY_SOURCE_SYSTEM
        ORDER BY ARM_LIFT_DATETIME DESC NULLS LAST, ROW_HASH DESC
    ) = 1
),

final AS (

    SELECT
        s.EVENTID,
        s.TRANSACTIONID,
        s.SOURCE_SYSTEM,
        s.EVENT_DATE,
        s.ARM_LIFT_DATETIME,
        s.LATITUDE,
        s.LONGITUDE,
        s.PICKUP_DISTANCE,
        s.VENDOR_MEDIA_PAGE,
        s.VEHICLE_NO,
        s.VEHICLE_SITE,
        s.VEHICLE_LOB,
        s.VIN,
        s.DRIVER_ID,
        s.DRIVER_NAME,
        s.DRIVER_COMMENTS,
        s.MATERIAL_CATEGORY,
        s.SCHEDULE_ID,
        s.SCHEDULE_SITE,
        s.SERVICE_CODE,
        s.COLLECT_INFO,
        s.CONTAINER_SERIALNO,
        s.SERVICE_UNIQUE_ID,
        s.CUSTOMER_NUMBER,
        s.ROUTE_ID,
        s.CUSTOMER_UNIQUE_ID,
        s.COMPANY_CODE,
        s.CUSTOMER_SITE,
        s.STATUS,
        s.LOB,
        s.OCS_ROUTE_ID,
        s.OCS_ROUTE_MATERIAL,
        s.AUDIT_ID,
        s.AUDIT_CREATE_DTM,
        s.AUDIT_UPDATE_DTM,
        s.CUSTOMER_MATERIAL_CATEGORY,
        s.CUST_NAME,
        s.CUST_ADDR,
        s.ASSOC_BY_SOURCE_SYSTEM,
        s.PARCEL_ID,
        s.CONFIDENCE_LEVEL,
        s.CONFIDENCE_FLAG,
        s.ASSOCIATION_CHANGED
    FROM dedup s

    {% if is_incremental() %}

    LEFT JOIN (
        SELECT
            EVENTID,
            ASSOC_BY_SOURCE_SYSTEM,
            {{ dbt_utils.generate_surrogate_key([
                'EVENTID',
                'TRANSACTIONID',
                'SOURCE_SYSTEM',
                'EVENT_DATE',
                'ARM_LIFT_DATETIME',
                'LATITUDE',
                'LONGITUDE',
                'PICKUP_DISTANCE',
                'VENDOR_MEDIA_PAGE',
                'VEHICLE_NO',
                'VEHICLE_SITE',
                'VEHICLE_LOB',
                'VIN',
                'DRIVER_ID',
                'DRIVER_NAME',
                'DRIVER_COMMENTS',
                'MATERIAL_CATEGORY',
                'SCHEDULE_ID',
                'SCHEDULE_SITE',
                'SERVICE_CODE',
                'COLLECT_INFO',
                'CONTAINER_SERIALNO',
                'SERVICE_UNIQUE_ID',
                'CUSTOMER_NUMBER',
                'ROUTE_ID',
                'CUSTOMER_UNIQUE_ID',
                'COMPANY_CODE',
                'CUSTOMER_SITE',
                'STATUS',
                'LOB',
                'OCS_ROUTE_ID',
                'OCS_ROUTE_MATERIAL',
                'CUSTOMER_MATERIAL_CATEGORY',
                'CUST_NAME',
                'CUST_ADDR',
                'ASSOC_BY_SOURCE_SYSTEM',
                'PARCEL_ID',
                'CONFIDENCE_LEVEL',
                'CONFIDENCE_FLAG',
                'ASSOCIATION_CHANGED'
            ]) }} AS ROW_HASH
        FROM {{ this }}
    ) t
        ON s.EVENTID = t.EVENTID
       AND s.ASSOC_BY_SOURCE_SYSTEM = t.ASSOC_BY_SOURCE_SYSTEM

    WHERE t.EVENTID IS NULL
       OR s.ROW_HASH <> t.ROW_HASH

    {% endif %}
)

SELECT *
FROM final