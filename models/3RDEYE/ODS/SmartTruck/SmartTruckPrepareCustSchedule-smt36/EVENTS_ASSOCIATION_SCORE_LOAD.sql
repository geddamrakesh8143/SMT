-- depends_on: {{ ref('smarttruck_3e_event_subscription_dbt') }}
{{
    config(
        materialized='incremental',
        incremental_strategy='merge',
        unique_key=['EVENTID', 'SOURCE_SYSTEM'],
        alias='EVENTS_ASSOCIATION_SCORE',
        on_schema_change='ignore',
        tags=['SMARTTRUCK_ODS_EVENTS']
    )
}}

WITH src AS (
    SELECT
        CAST(EVENTID AS VARCHAR(50)) AS EVENTID,
        CAST(SOURCE_SYSTEM AS VARCHAR(10)) AS SOURCE_SYSTEM,
        CAST(PARCEL_ID AS VARCHAR(50)) AS PARCEL_ID,
        CAST(CONFIDENCE_LEVEL AS VARCHAR(50)) AS CONFIDENCE_LEVEL,
        CAST(CONFIDENCE_FLAG AS VARCHAR(50)) AS CONFIDENCE_FLAG,
        CAST(TRANSACTIONID AS VARCHAR(255)) AS TRANSACTIONID,

        {{ smt_audit_id() }} AS AUDIT_ID,
        CAST(CURRENT_TIMESTAMP() AS TIMESTAMP_NTZ(9)) AS AUDIT_CREATE_DTM,
        CAST(CURRENT_TIMESTAMP() AS TIMESTAMP_NTZ(9)) AS AUDIT_UPDATE_DTM,

        {{ dbt_utils.generate_surrogate_key([
            'EVENTID',
            'SOURCE_SYSTEM',
            'PARCEL_ID',
            'CONFIDENCE_LEVEL',
            'CONFIDENCE_FLAG',
            'TRANSACTIONID'
        ]) }} AS ROW_HASH
        FROM {{ source('3rdeye_stg', 'TEMP_SMT01_EVENTS_ASSOC_VW') }}
    
),

-- Collapse the source to one row per merge key so Snowflake MERGE never sees
-- multiple source rows matching the same target row (error 100090).
-- No natural recency column; ROW_HASH gives a deterministic (stable) winner.
dedup AS (
    SELECT *
    FROM src
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY EVENTID, SOURCE_SYSTEM
        ORDER BY ROW_HASH DESC
    ) = 1
),

final AS (

    SELECT
        s.EVENTID,
        s.SOURCE_SYSTEM,
        s.PARCEL_ID,
        s.CONFIDENCE_LEVEL,
        s.CONFIDENCE_FLAG,
        s.AUDIT_ID,
        s.AUDIT_CREATE_DTM,
        s.AUDIT_UPDATE_DTM,
        s.TRANSACTIONID
    FROM dedup s

    {% if is_incremental() %}

    LEFT JOIN (
        SELECT
            EVENTID,
            SOURCE_SYSTEM,
            {{ dbt_utils.generate_surrogate_key([
                'EVENTID',
                'SOURCE_SYSTEM',
                'PARCEL_ID',
                'CONFIDENCE_LEVEL',
                'CONFIDENCE_FLAG',
                'TRANSACTIONID'
            ]) }} AS ROW_HASH
        FROM {{ this }}
    ) t
        ON s.EVENTID = t.EVENTID
       AND s.SOURCE_SYSTEM = t.SOURCE_SYSTEM

    WHERE t.EVENTID IS NULL
       OR s.ROW_HASH <> t.ROW_HASH

    {% endif %}
)

SELECT *
FROM final