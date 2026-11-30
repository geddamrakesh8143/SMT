{{
    config(
        materialized='incremental',
        alias='resi_cntrct_mtnc_cust_post_update'        
    )
}}

select * from {{ ref('fct_resi_cntrct_mtnc_cust_post_update') }}