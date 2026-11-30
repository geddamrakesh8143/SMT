
{{
    config(
        materialized='incremental',
        unique_key=['PRIMARY_KEY'] ,
        pre_hook="DELETE FROM {{ source('resiaddress_ods', 'resi_aae_outbound_smarttruck_archive') }}
                    where TO_DATE(AUDIT_DTM) <= CURRENT_DATE()-730",
        post_hook="DELETE FROM {{ source('resiaddress_ods', 'resi_aae_outbound_smarttruck') }}
                    where ifnull(TO_DATE(AUDIT_DTM),'1900-01-01') <= CURRENT_DATE()-180"
    )
}}

with resiaddress_ods_resi_aae_outbound_smarttruck as (

    select * from {{ source('resiaddress_ods', 'resi_aae_outbound_smarttruck') }}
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
FROM resiaddress_ods_resi_aae_outbound_smarttruck
where ifnull(TO_DATE(AUDIT_DTM),'1900-01-01') <= CURRENT_DATE()-180
