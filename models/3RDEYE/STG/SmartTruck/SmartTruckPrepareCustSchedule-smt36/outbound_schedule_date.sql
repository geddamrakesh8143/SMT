{{
    config(
        pre_hook = '{{truncate_table(this)}}',
        incremental_strategy = 'append',
        materialized = 'incremental'
    ) 
}}

SELECT schedule_date FROM {{ source('3rdeye_stg','outbound_schedule_date_query_vw') }}
