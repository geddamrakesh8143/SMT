{{
    config(
        materialized='incremental',
        alias='resi_cntrct_mtnc_real_routed_cust'
    )
}}

select * from {{ ref('fct_resi_cntrct_mtnc_real_routed_cust') }}