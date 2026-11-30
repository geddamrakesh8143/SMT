{{
    config(
        materialized='incremental',
        unique_key='EVENT_ID',
        incremental_strategy='merge',
        post_hook= "INSERT INTO {{ source('resiaddress_stg', 'ML_SYNTHETIC_ROUTE_JOB_RUN_DETAIL') }}
        SELECT 'ML_SYN_RTE_STG2_LND_TO_ODS' AS JOB_NAME
        ,'completed' AS JOB_STATUS
        ,(
        SELECT DATEADD(minute,(SELECT ATTR_VALUE FROM {{ source('reference_ods', 'st_config_attr') }} WHERE CONFIG_ID_1='ST_ML_SYN_ROUTE_STG2' ),
        max(batch_end_timestamp))
        FROM {{ source('resiaddress_stg', 'ML_SYNTHETIC_ROUTE_JOB_RUN_DETAIL') }}
        WHERE JOB_STATUS = 'completed'
            AND JOB_NAME = 'ML_SYN_RTE_STG2_LND_TO_ODS'
        ) AS batch_start_timestamp
       ,(
        SELECT MAX(CAST(output_timestamp AS TIMESTAMP)) MAX_OUTPUT_TIMESTAMP
        FROM {{ source('resiaddress_lnd', 'ML_SYNTHETIC_ROUTE_COMPLETE_SUBSCRIPTION') }}
        ) AS batch_end_timestamp
        ,current_timestamp() AS Row_create_DTM
        ,current_timestamp() AS Row_update_DTM" 
    )       
}}


with ML_SYNTHETIC_ROUTE_COMPLETE_SUBSCRIPTION  as (

    select * from {{ source('resiaddress_lnd', 'ML_SYNTHETIC_ROUTE_COMPLETE_SUBSCRIPTION') }}),

ML_SYNTHETIC_ROUTE_JOB_RUN_DETAIL as (

    select * from {{ source('resiaddress_stg', 'ML_SYNTHETIC_ROUTE_JOB_RUN_DETAIL') }} WHERE JOB_NAME = 'ML_SYN_RTE_STG2_LND_TO_ODS' AND JOB_STATUS = 'completed'
),

CURRENT_BATCH AS (
SELECT EVENT_ID,
TRANSACTION_ID,
Y_PROB_WEIGHTED_S2,
AQ_REDUCTION_FLAG_S2,
CAST(output_timestamp AS TIMESTAMP) OUTPUT_TIMESTAMP,
CURRENT_TIMESTAMP() AUDIT_DTM,
WML_ID,
row_number() OVER(partition by EVENT_ID ORDER BY CAST(output_timestamp AS TIMESTAMP) desc) AS ROWNUM
FROM ML_SYNTHETIC_ROUTE_COMPLETE_SUBSCRIPTION
WHERE OUTPUT_TIMESTAMP > 
(SELECT DATEADD(minute,(SELECT ATTR_VALUE FROM {{ source('reference_ods', 'st_config_attr') }}
                            WHERE CONFIG_ID_1='ST_ML_SYN_ROUTE_STG2'),
                         max(batch_end_timestamp)) FROM ML_SYNTHETIC_ROUTE_JOB_RUN_DETAIL)
AND OUTPUT_TIMESTAMP <=  (SELECT MAX(CAST(output_timestamp AS TIMESTAMP)) FROM  ML_SYNTHETIC_ROUTE_COMPLETE_SUBSCRIPTION )
)

SELECT EVENT_ID,TRANSACTION_ID,Y_PROB_WEIGHTED_S2,AQ_REDUCTION_FLAG_S2,OUTPUT_TIMESTAMP,AUDIT_DTM,WML_ID
FROM CURRENT_BATCH WHERE ROWNUM=1