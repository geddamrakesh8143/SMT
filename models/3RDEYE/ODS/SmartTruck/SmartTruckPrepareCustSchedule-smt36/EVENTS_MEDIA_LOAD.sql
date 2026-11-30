-- depends_on: {{ ref('smarttruck_3e_event_subscription_dbt') }}
{{
    config(
        materialized='incremental',
        incremental_strategy='merge',
        unique_key=['EVENTID', 'CAMERA_ID', 'MEDIA_NAME'],
        alias='EVENTS_MEDIA',
        on_schema_change='ignore',
        tags=['SMARTTRUCK_ODS_EVENTS']
    )
}}

WITH src AS (
    SELECT
        CAST(EVENTID AS VARCHAR(50)) AS EVENTID,
        CAST(SOURCE_SYSTEM AS VARCHAR(10)) AS SOURCE_SYSTEM,
        CAST(CAMERA_ID AS NUMBER(38,0)) AS CAMERA_ID,
        CAST(MEDIA_NAME AS VARCHAR(255)) AS MEDIA_NAME,
        CAST(MEDIA_URL AS VARCHAR(255)) AS MEDIA_URL,
        CAST(CONTENT_TYPE AS VARCHAR(20)) AS CONTENT_TYPE,
        CAST(SOURCE_MEDIA_URL AS VARCHAR(255)) AS SOURCE_MEDIA_URL,
        CAST(CAMERA_POSITION AS VARCHAR(20)) AS CAMERA_POSITION,
        CAST(TRANSACTIONID AS VARCHAR(255)) AS TRANSACTIONID,
        CAST(BLURRED_URL AS VARCHAR(255)) AS BLURRED_URL,

        {{ smt_audit_id() }} AS AUDIT_ID,
        CAST(CURRENT_TIMESTAMP() AS TIMESTAMP_NTZ(9)) AS AUDIT_CREATE_DTM,
        CAST(CURRENT_TIMESTAMP() AS TIMESTAMP_NTZ(9)) AS AUDIT_UPDATE_DTM,

        {{ dbt_utils.generate_surrogate_key([
            'EVENTID',
            'SOURCE_SYSTEM',
            'CAMERA_ID',
            'MEDIA_NAME',
            'MEDIA_URL',
            'CONTENT_TYPE',
            'SOURCE_MEDIA_URL',
            'CAMERA_POSITION',
            'TRANSACTIONID',
            'BLURRED_URL'
        ]) }} AS ROW_HASH

    FROM {{ source('3rdeye_stg', 'TEMP_SMT01_EVENTS_MEDIA_VW') }}
),

-- Collapse the source to one row per merge key so Snowflake MERGE never sees
-- multiple source rows matching the same target row (error 100090).
-- No natural recency column; ROW_HASH gives a deterministic (stable) winner.
dedup AS (
    SELECT *
    FROM src
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY EVENTID, CAMERA_ID, MEDIA_NAME
        ORDER BY ROW_HASH DESC
    ) = 1
),

final AS (

    SELECT
        s.EVENTID,
        s.SOURCE_SYSTEM,
        s.CAMERA_ID,
        s.MEDIA_NAME,
        s.MEDIA_URL,
        s.CONTENT_TYPE,
        s.SOURCE_MEDIA_URL,
        s.CAMERA_POSITION,
        s.AUDIT_ID,
        s.AUDIT_CREATE_DTM,
        s.AUDIT_UPDATE_DTM,
        s.TRANSACTIONID,
        s.BLURRED_URL
    FROM dedup s

    {% if is_incremental() %}

    LEFT JOIN (
        SELECT
            EVENTID,
            CAMERA_ID,
            MEDIA_NAME,
            {{ dbt_utils.generate_surrogate_key([
                'EVENTID',
                'SOURCE_SYSTEM',
                'CAMERA_ID',
                'MEDIA_NAME',
                'MEDIA_URL',
                'CONTENT_TYPE',
                'SOURCE_MEDIA_URL',
                'CAMERA_POSITION',
                'TRANSACTIONID',
                'BLURRED_URL'
            ]) }} AS ROW_HASH
        FROM {{ this }}
    ) t
        ON s.EVENTID = t.EVENTID
       AND s.CAMERA_ID = t.CAMERA_ID
       AND s.MEDIA_NAME = t.MEDIA_NAME

    WHERE t.EVENTID IS NULL
       OR s.ROW_HASH <> t.ROW_HASH

    {% endif %}
)

SELECT *
FROM final