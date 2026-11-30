{{
    config(
        materialized='incremental',
        unique_key='EVENT_ID',
        incremental_strategy='merge'
      )  
}}

with ML_SYNTHETIC_ROUTE_COMPLETE_SUBSCRIPTION  as (

    select * from {{ source('resiaddress_ods','ml_synthetic_route_complete_subscription') }}
),
resi_aae_outbound_smarttruck as (

    select * from {{ source('resiaddress_ods', 'resi_aae_outbound_smarttruck') }} 
),
ST_CONFIG_ATTR AS (
   Select * FROM {{ source('reference_ods', 'st_config_attr') }}
),

stage2_outbound AS (
   Select * FROM {{ source('resiaddress_ods', 'resi_aae_stage2_outbound_smarttruck') }}
)

SELECT * FROM 
(
select
	A.EVENT_ID,
	A.TRANSACTION_ID,
	A.AQ_REDUCTION_FLAG_S2 as confidence_flag,
	A.Y_PROB_WEIGHTED_S2 CONFIDENCE_LEVEL,
	A.WML_ID,
	A.AUDIT_DTM as Stg2_audit_ods_dtm,
	B.AUDIT_DTM AS Stg1_audit_dtm,
	CASE WHEN C.EVENT_ID IS NULL THEN  CURRENT_TIMESTAMP() ELSE C.audit_dtm END audit_dtm,
	CASE WHEN timediff('minute',B.AUDIT_DTM,CURRENT_TIMESTAMP()) > REF.ATTR_VALUE THEN 1 ELSE 0 END STG2_DELAY_FLAG
	
from
	ML_SYNTHETIC_ROUTE_COMPLETE_SUBSCRIPTION A
    INNER join resi_aae_outbound_smarttruck   B on  B.EVENT_ID= A.EVENT_ID 
    Join ST_CONFIG_ATTR REF ON 1=1
    LEFT JOIN stage2_outbound C on A.EVENT_ID=C.EVENT_ID
where 	A.AUDIT_DTM >= current_date -7 
and   nvl(B.CONFIDENCE_FLAG,'X') not in ('Mega_Parcel' ,'mega_parcel') 
and REF.CONFIG_ID_1='ST_RESI_OUTBOUND_STG2'	
and ( (C.event_id is null) or (( A.AQ_REDUCTION_FLAG_S2 <> C.CONFIDENCE_FLAG 
or A.Y_PROB_WEIGHTED_S2 <> C.CONFIDENCE_LEVEL))   ) 
) WHERE STG2_DELAY_FLAG=1

