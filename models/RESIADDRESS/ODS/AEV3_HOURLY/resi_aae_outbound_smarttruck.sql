
{{
    config(
        materialized='incremental',
        unique_key=['EVENT_ID'] ,
        merge_exclude_columns=['AUDIT_ID','AUDIT_DTM'] 

    )
}}

with resiaddress_ods_fct_customer_identification as (

    select * from {{ ref('fct_customer_identification') }}
),

resiaddress_ods_resi_aae_outbound_smarttruck as (

    select * from {{ source('resiaddress_ods', 'resi_aae_outbound_smarttruck') }} --{{ ref('RESI_AAE_OUTBOUND_SMARTTRUCK') }}
),

resiaddress_ods_dim_mega_parcel_address_vw as (

    select * from {{ source('resiaddress_ods', 'dim_mega_parcel_address_vw') }}
)


SELECT DISTINCT 
       PRIMARY_KEY
      ,TRANSACTION_ID
      ,EVENT_ID
      ,CONFIDENCE_LEVEL
      ,CONFIDENCE_FLAG
      ,CUSTOMER_UNIQUE_ID
      ,CUSTOMER_NUMBER
      ,COMPANY_CODE
      ,CUSTOMER_SITE
      ,CUSTOMER_NAME
      ,CUSTOMER_ADDRESS
      ,CUSTOMER_MATERIAL_CATEGORY
      ,SERVICE_CODE
      ,SERVICE_UNIQUE_ID
      ,SERVICE_DESCRIPTION
      ,COLLECT_INFO
      ,PILOT_FLG
      ,AUDIT_ID
      ,AUDIT_DTM
FROM
(
select DISTINCT
       a.PRIMARY_KEY
      ,a.EVENT_TRANSACTION_ID as TRANSACTION_ID
      ,a.EVENT_ID
      --,COALESCE(a.Y_PROB_WEIGHTED_S1,a.CONFIDENCE_LEVEL) as CONFIDENCE_LEVEL
      ,CASE WHEN IFNULL(a.Y_PROB_WEIGHTED_S1,'0') > '0' THEN Y_PROB_WEIGHTED_S1 
            WHEN IFNULL(a.CONFIDENCE_LEVEL,'0') <> '0' and IFNULL(a.Y_PROB_WEIGHTED_S1,'0') = '0' then CONFIDENCE_LEVEL
       ELSE '0' END as CONFIDENCE_LEVEL
      /*,CASE WHEN CONFIDENCE_LEVEL >= 0.9 then 'High' else 'Low' END as CONFIDENCE_FLAG */
      ,CASE WHEN b.wml_id is not null then 'mega_parcel'
            WHEN b.wml_id is null and ifnull(AQ_REDUCTION_FLAG_S1,'') <> '' THEN AQ_REDUCTION_FLAG_S1
            WHEN b.wml_id is null and ifnull(AQ_REDUCTION_FLAG_S1,'') = '' and CONFIDENCE_LEVEL >= 0.9 THEN 'High' 
        ELSE 'Low' END as CONFIDENCE_FLAG
      ,a.CUSTOMER_UNIQUE_NO as CUSTOMER_UNIQUE_ID
      ,a.CUSTOMER_NO AS CUSTOMER_NUMBER
      ,a.COMPANY AS COMPANY_CODE
      ,a.SITE_CD AS CUSTOMER_SITE
      ,CASE WHEN a.customer_unique_no <> '0' AND IFNULL(a.MAS_OWNER_NAME,'') <>'' THEN a.MAS_OWNER_NAME
            WHEN a.customer_unique_no <> '0' AND IFNULL(a.MAS_OWNER_NAME,'') = '' THEN a.OWNER 
            ELSE NULL END AS CUSTOMER_NAME
      ,concat(ifnull(a.address_number,''),' ',ifnull(a.street_name_pre_directional,''),' ',ifnull(a.street_name,''),' ',ifnull(a.street_name_post_type,''),' ',ifnull(a.place_name,''),' ',ifnull(a.state_name,'')) AS CUSTOMER_ADDRESS
      ,a.MATERIAL_CATEGORY AS CUSTOMER_MATERIAL_CATEGORY
      ,a.SVCODE AS SERVICE_CODE
      ,a.SVCUNQ::INT AS SERVICE_UNIQUE_ID
      ,'' AS SERVICE_DESCRIPTION
      ,a.COLLECT_INFO AS COLLECT_INFO
      ,'Y' as PILOT_FLG
      ,'' AS AUDIT_ID
      ,CAST(CURRENT_TIMESTAMP() AS TIMESTAMP_LTZ(9)) AS AUDIT_DTM
FROM resiaddress_ods_fct_customer_identification a 
LEFT JOIN resiaddress_ods_dim_mega_parcel_address_vw b ON a.wml_id = b.wml_id
where ifnull(event_id,'0') <> '0' AND UPDATEDTM >= dateadd(hour,-2, (select max(UPDATEDTM) from resiaddress_ods_fct_customer_identification))
AND event_id not in (
                            select distinct event_id from  resiaddress_ods_resi_aae_outbound_smarttruck where TO_DATE(AUDIT_DTM) >= (select MAX(TO_DATE(AUDIT_DTM)) from resiaddress_ods_resi_aae_outbound_smarttruck) - 60
                          )
qualify row_number() over(partition by a.event_id order by a.event_id)=1
) x



