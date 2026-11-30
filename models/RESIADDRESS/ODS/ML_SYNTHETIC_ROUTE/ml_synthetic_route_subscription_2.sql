
/*snowflake_warehouse = 'ELEMENTS_WH',*/
{{
    config(
        materialized='incremental',
        unique_key='COMPOSITE_PKEY',
        incremental_strategy='delete+insert',
        pre_hook="INSERT INTO {{ source('resiaddress_stg', 'ML_SYNTHETIC_ROUTE_JOB_RUN_DETAIL') }}
        SELECT 'ML_SYNTHETIC_ROUTE_LND_TO_ODS' AS JOB_NAME
        ,'in_progress' AS JOB_STATUS
        ,(
        SELECT DATEADD(minute,-5,max(batch_end_timestamp))
        FROM {{ source('resiaddress_stg', 'ML_SYNTHETIC_ROUTE_JOB_RUN_DETAIL') }}
        WHERE JOB_STATUS = 'completed'
            AND JOB_NAME = 'ML_SYNTHETIC_ROUTE_LND_TO_ODS'
        ) AS batch_start_timestamp
       ,(
        SELECT MAX(AUDIT_DATE) MAX_AUDIT_DATE
        FROM {{ source('resiaddress_lnd', 'ML_SYNTHETIC_ROUTE_SUBSCRIPTION') }}
        ) AS batch_end_timestamp
        ,current_timestamp() AS Row_create_DTM
        ,current_timestamp() AS Row_update_DTM",
        post_hook="UPDATE {{source('resiaddress_stg', 'ML_SYNTHETIC_ROUTE_JOB_RUN_DETAIL')}}
        SET JOB_STATUS='completed' 
        WHERE JOB_STATUS='in_progress' 
        and JOB_NAME='ML_SYNTHETIC_ROUTE_LND_TO_ODS'"
    )
}}


with 
ML_SYNTHETIC_ROUTE_JOB_RUN_DETAIL as (

    select * from {{ source('resiaddress_stg', 'ML_SYNTHETIC_ROUTE_JOB_RUN_DETAIL') }} 
    WHERE JOB_NAME = 'ML_SYNTHETIC_ROUTE_LND_TO_ODS'
),
ML_SYNTHETIC_ROUTE_SUBSCRIPTION  as (

    select * from {{ source('resiaddress_lnd', 'ML_SYNTHETIC_ROUTE_SUBSCRIPTION') }}
    WHERE audit_date >
(select BATCH_START_TIMESTAMP
 from ML_SYNTHETIC_ROUTE_JOB_RUN_DETAIL
 WHERE JOB_STATUS='in_progress' and JOB_NAME='ML_SYNTHETIC_ROUTE_LND_TO_ODS')
 AND audit_date<=
 (select BATCH_END_TIMESTAMP
 from ML_SYNTHETIC_ROUTE_JOB_RUN_DETAIL 
 WHERE JOB_STATUS='in_progress' and JOB_NAME='ML_SYNTHETIC_ROUTE_LND_TO_ODS')

),

ML_SYNTHETIC_ROUTE_CURRENT_BATCH AS
(SELECT * FROM (SELECT 
SRC_PAYLOAD:vehicle_id as VEHICLE_NO,
SRC_PAYLOAD:route_date ROUTE_DATE,
SRC_PAYLOAD:route_id ROUTE_ID,
SRC_payload:route_key ROUTE_KEY,
ROUTE_DATE||'|'||VEHICLE_NO||'|'||ROUTE_ID||'|'||ROUTE_KEY PARTITION_KEY,
SRC_PAYLOAD:route_date,
SRC_PAYLOAD:route_id,
SRC_payload:route_key,
A.*,
row_number() OVER(partition by PARTITION_KEY ORDER BY SRC_PAYLOAD:transaction_date_time desc) AS ROWNUM
FROM 
ML_SYNTHETIC_ROUTE_SUBSCRIPTION A
)  WHERE ROWNUM=1)
,

ML_SYNTHETIC_ROUTE_FLATTENED_DATA AS(
SELECT
  A.SRC_PAYLOAD:transaction_id TRANSACTION_ID,
  A.SRC_PAYLOAD:vehicle_id as VEHICLE_NO,

  A.SRC_PAYLOAD:route_id ROUTE_ID,
  A.SRC_payload:route_key ROUTE_KEY,
  A.SRC_payload:site SITE_CD,
  p.value:edge_id EDGE_ID,
  p.value:wml_id WML_ID,
  p.value:parcel_owner OWNER,
  p.value:parcel_addr ADDRESS,
  p.value:city CITY,
  p.value:state STATE,
  p.value:zip ZIP,
  p.value:event_id EVENT_ID,
  p.value:event_transaction_id EVENT_TRANSACTION_ID,
  SPLIT(p.value:service_time,'Z')[0]::DATETIME ARM_LIFT_DATETIME,
  current_timestamp() CREATE_DTM,
  current_timestamp() MODIFY_DTM,
  p.value:material_category MATERIAL_CATEGORY,
  p.value:route_material ROUTEMATERIAL,
  A.SRC_PAYLOAD:route_date ROUTE_DATE,
  p.value:confidence_level CONFIDENCE_LEVEL,
  p.value:latitude SERVICE_LAT,
  p.value:longitude SERVICE_LON,
  p.value:parcel_centroid_lat PARCEL_CENTROID_LAT,
  p.value:parcel_centroid_long PARCEL_CENTROID_LON,
  p.value:aq_reduction_flag_s1 aq_reduction_flag_s1,
  p.value:y_prob_weighted y_prob_weighted_s1,
  ROUTE_DATE||'|'||VEHICLE_NO||'|'||ROUTE_ID||'|'||ROUTE_KEY COMPOSITE_PKEY
FROM ML_SYNTHETIC_ROUTE_CURRENT_BATCH  A,
lateral flatten(input=> A.SRC_PAYLOAD,path => 'syn_route') p
)

SELECT B.* FROM ML_SYNTHETIC_ROUTE_FLATTENED_DATA B