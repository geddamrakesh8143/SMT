{{
    config(
        pre_hook = '{{truncate_table(this)}}',
        incremental_strategy = 'append',
        materialized = 'incremental'
    )
}}

select * from {{ source('presentation_resiaddress', 'dim_customer_mas_srvc_ssry_pre_create_vw') }}