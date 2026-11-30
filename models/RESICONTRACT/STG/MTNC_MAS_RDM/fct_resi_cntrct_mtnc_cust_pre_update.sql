{{
    config(
        materialized='table',
        alias='resi_cntrct_mtnc_cust_pre_update'        
    )
}}

select * from {{ source('presentation_resiaddress', 'resi_cntrct_mtnc_cust_update_load_vw') }}