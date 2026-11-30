{{
    config(
        materialized='table',
        alias='resi_cntrct_mtnc_cust_post_update'        
    )
}}

select * from {{ source('resicontract_stg', 'resi_cntrct_mtnc_cust_post_update_load_vw') }}