{{
    config(
        pre_hook = '{{truncate_table(this)}}',
        incremental_strategy = 'append',
        materialized = 'incremental'
    )
}}
select * from {{ source('resicontract_stg', 'fct_resi_cntrct_mtnc_touch_by_agent_vw') }}
