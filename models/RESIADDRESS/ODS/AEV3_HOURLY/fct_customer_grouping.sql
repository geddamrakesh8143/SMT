{{
    config(
        materialized='table'
    )
}}

with resiaddress_ods_fct_xref_customer_wml_id as (

    select * from {{ ref('fct_xref_customer_wml_id') }}
  
),

resiaddress_ods_fct_cust_account_services as (

    select * from {{ ref('fct_cust_account_services') }} 
)

   select a.*
         ,b.waste_type_desc
         ,b.svcode
         ,b.svcunq
         ,b.collect_info
         ,b.service_days
         ,b.lob_name
         ,b.lob
   from resiaddress_ods_fct_xref_customer_wml_id a
   JOIN (
            select distinct customer_unique_no
                           ,CASE WHEN waste_type_desc IN ('ORGANIC','YARD WASTE ORGANIC','ORGANIC YARD WASTE') THEN 'YARD WASTE ORGANIC' ELSE waste_type_desc END as waste_type_desc
                           ,svcode
                           ,svcunq
                           ,IFNULL(collect_info,'') as collect_info
                           ,ifnull(service_days,'') as service_days
                           ,IFNULL(LOB,'') as LOB
                           ,IFNULL(LOB_NAME,'') as LOB_NAME
            FROM resiaddress_ods_fct_cust_account_services
            --pick records with collect info values
            QUALIFY ROW_NUMBER() OVER(PARTITION BY CUSTOMER_UNIQUE_NO,WASTE_TYPE_DESC ORDER BY ifnull(collect_info,'zz'), IFNULL(SVCODE,'') DESC ,SVCUNQ )=1
        )b 
   ON a.customer_unique_no = b.customer_unique_no
   where ifnull(b.svcode,'') <> ''
   QUALIFY ROW_NUMBER() OVER(PARTITION BY a.SOURCE_ID,a.CUSTOMER_UNIQUE_NO,a.RESIDENCY_IDENTIFIER,WASTE_TYPE_DESC,SVCODE,SVCUNQ,COLLECT_INFO,SERVICE_DAYS,LOB_NAME,LOB ORDER BY RESIDENCY_IDENTIFIER)=1 