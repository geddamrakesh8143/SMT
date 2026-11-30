{{
    config(
        materialized='table',
        alias='resi_cntrct_mtnc_cust_pre_update_routed_customer_list'        
    )
}}

select * from {{ source('resicontract_stg', 'resi_cntrct_mtnc_cust_pre_update_routed_customer_list_vw') }}