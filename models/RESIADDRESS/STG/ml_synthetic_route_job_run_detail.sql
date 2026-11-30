{{
    config(
        materialized='incremental',
        unique_key=['JOB_NAME','BATCH_START_TIMESTAMP','BATCH_END_TIMESTAMP','ROW_CREATE_DTM','ROW_UPDATE_DTM'],
        incremental_strategy='merge',
        merge_exclude_columns=['BATCH_START_TIMESTAMP','BATCH_END_TIMESTAMP','ROW_CREATE_DTM','ROW_UPDATE_DTM']
    )
}}

SELECT  A.JOB_NAME
        ,'failed' JOB_STATUS
        ,A.BATCH_START_TIMESTAMP
        ,A.BATCH_END_TIMESTAMP
        ,A.ROW_CREATE_DTM
        ,ROW_UPDATE_DTM
        FROM {{ source('resiaddress_stg', 'ML_SYNTHETIC_ROUTE_JOB_RUN_DETAIL') }} A
        WHERE JOB_STATUS='in_progress' and JOB_NAME='ML_SYNTHETIC_ROUTE_LND_TO_ODS'