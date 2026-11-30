-- depends_on: {{ ref('smarttruck_3e_event_subscription_dbt') }}
{{
    config(
        materialized='incremental',
        incremental_strategy='merge',
        unique_key=['EVENTID', 'SOURCE_SYSTEM', 'REVIEWED_EVENT_TYPE'],
        alias='REVIEWED_EVENTS',
        on_schema_change='ignore',
        tags=['SMARTTRUCK_ODS_EVENTS']
    )
}}

WITH src AS (
    SELECT
        CAST(EVENTID AS VARCHAR(50)) AS EVENTID,
        CAST(TRANSACTIONID AS VARCHAR(255)) AS TRANSACTIONID,
        CAST(SOURCE_SYSTEM AS VARCHAR(10)) AS SOURCE_SYSTEM,
        CAST(REVIEWED_EVENT_TYPE AS VARCHAR(50)) AS REVIEWED_EVENT_TYPE,
        CAST(REVIEWER_NAME AS VARCHAR(100)) AS REVIEWER_NAME,
        CAST(REVIEW_DATE AS TIMESTAMP_NTZ(9)) AS REVIEW_DATE,
        CAST(CAMERA_ID AS NUMBER(38,0)) AS CAMERA_ID,
        CAST(MEDIA_NAME AS VARCHAR(255)) AS MEDIA_NAME,
        CAST(ML_PRIORITY AS VARCHAR(5)) AS ML_PRIORITY,
        CAST(ACTION_REQUIRED AS VARCHAR(1)) AS ACTION_REQUIRED,
        CAST(ML_MODELID AS VARCHAR(100)) AS ML_MODELID,
        CAST(ML_SOURCE AS VARCHAR(100)) AS ML_SOURCE,
        CAST(CUSTOMER_MATERIAL_CATEGORY AS VARCHAR(50)) AS CUSTOMER_MATERIAL_CATEGORY,
        CAST(DRIVER_COMMENTS AS VARCHAR(1000)) AS DRIVER_COMMENTS,

        CAST(NULL AS VARCHAR(255)) AS CUST_NAME,
        CAST(NULL AS VARCHAR(255)) AS CUST_ADDR,

        {{ smt_audit_id() }} AS AUDIT_ID,
        CAST(CURRENT_TIMESTAMP() AS TIMESTAMP_NTZ(9)) AS AUDIT_CREATE_DTM,
        CAST(CURRENT_TIMESTAMP() AS TIMESTAMP_NTZ(9)) AS AUDIT_UPDATE_DTM,

        {{ dbt_utils.generate_surrogate_key([
            'EVENTID',
            'SOURCE_SYSTEM',
            'REVIEWED_EVENT_TYPE',
            'REVIEWER_NAME',
            'REVIEW_DATE',
            'CAMERA_ID',
            'MEDIA_NAME',
            'ML_PRIORITY',
            'ACTION_REQUIRED',
            'ML_MODELID',
            'ML_SOURCE',
            'TRANSACTIONID',
            'CUSTOMER_MATERIAL_CATEGORY',
            'DRIVER_COMMENTS'
        ]) }} AS ROW_HASH

    FROM {{ source('3rdeye_stg', 'TEMP_SMT01_REVIEWED_EVENTS_VW') }}
),

-- Collapse the source to one row per merge key so Snowflake MERGE never sees
-- multiple source rows matching the same target row (error 100090).
-- Keep the most recently reviewed row for each key.
dedup AS (
    SELECT *
    FROM src
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY EVENTID, SOURCE_SYSTEM, REVIEWED_EVENT_TYPE
        ORDER BY REVIEW_DATE DESC NULLS LAST, ROW_HASH DESC
    ) = 1
),

final AS (

    SELECT
        s.EVENTID,
        s.SOURCE_SYSTEM,
        s.REVIEWED_EVENT_TYPE,
        s.REVIEWER_NAME,
        s.REVIEW_DATE,
        s.CAMERA_ID,
        s.MEDIA_NAME,
        s.ML_PRIORITY,
        s.ACTION_REQUIRED,
        s.ML_MODELID,
        s.ML_SOURCE,
        s.AUDIT_ID,
        s.AUDIT_CREATE_DTM,
        s.AUDIT_UPDATE_DTM,
        s.TRANSACTIONID,
        s.CUSTOMER_MATERIAL_CATEGORY,
        s.CUST_NAME,
        s.CUST_ADDR,
        s.DRIVER_COMMENTS
    FROM dedup s

    {% if is_incremental() %}

    LEFT JOIN (
        SELECT
            EVENTID,
            SOURCE_SYSTEM,
            REVIEWED_EVENT_TYPE,
            {{ dbt_utils.generate_surrogate_key([
                'EVENTID',
                'SOURCE_SYSTEM',
                'REVIEWED_EVENT_TYPE',
                'REVIEWER_NAME',
                'REVIEW_DATE',
                'CAMERA_ID',
                'MEDIA_NAME',
                'ML_PRIORITY',
                'ACTION_REQUIRED',
                'ML_MODELID',
                'ML_SOURCE',
                'TRANSACTIONID',
                'CUSTOMER_MATERIAL_CATEGORY',
                'DRIVER_COMMENTS'
            ]) }} AS ROW_HASH
        FROM {{ this }}
    ) t
        ON s.EVENTID = t.EVENTID
       AND s.SOURCE_SYSTEM = t.SOURCE_SYSTEM
       AND s.REVIEWED_EVENT_TYPE = t.REVIEWED_EVENT_TYPE

    WHERE t.EVENTID IS NULL
       OR s.ROW_HASH <> t.ROW_HASH

    {% endif %}
)

SELECT *
FROM final