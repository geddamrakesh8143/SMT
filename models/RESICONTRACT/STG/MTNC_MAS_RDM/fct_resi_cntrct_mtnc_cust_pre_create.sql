{{
    config(
        materialized='table',
        alias='resi_cntrct_mtnc_cust_pre_create'        
    )
}}

select * from {{ source('presentation_resiaddress', 'dim_customer_mas_vw_prd') }}
