{{
    config(
        materialized='table',
        pre_hook = "drop table if exists {{ source('resicontract_stg', 'resi_cntrct_mtnc_cust_pre_create') }} ",
        post_hook = "alter table {{ this }} rename to {{ source('resicontract_stg', 'resi_cntrct_mtnc_cust_pre_create') }}"
            
    )
}}

select * from {{ source('presentation_resiaddress', 'dim_customer_mas_vw_prd_create') }}