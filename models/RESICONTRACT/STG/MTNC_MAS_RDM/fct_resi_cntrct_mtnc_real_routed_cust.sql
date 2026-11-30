{{
    config(
        materialized='table',
        alias='resi_cntrct_mtnc_real_routed_cust'        
    )
}}


SELECT
(select BATCH_ID from {{ ref('fct_resi_cntrct_mtnc_batch_id') }}) BATCH_ID ,
CUSTOMER_UNIQUE_NO,
SUM(CASE WHEN FR_ROUTE_NUM IS NOT NULL THEN 1 ELSE 0 END)  num_real_routes,
CASE WHEN SUM(CASE WHEN FR_ROUTE_NUM IS NOT NULL THEN 1 ELSE 0 END) >0 THEN 1 ELSE 0 END ROUTED_CUSTOMER_FLAG
FROM 
(select * from {{ source('resiaddress_ods', 'dim_cust_mas_routes_elg_vw') }} )
GROUP BY 1,2
