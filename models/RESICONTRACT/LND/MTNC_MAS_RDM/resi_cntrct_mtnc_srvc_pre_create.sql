{{
    config(
        materialized='incremental',
        alias='resi_cntrct_mtnc_srvc_pre_create'
    )
}}

select * from {{ ref('fct_resi_cntrct_mtnc_srvc_pre_create') }}