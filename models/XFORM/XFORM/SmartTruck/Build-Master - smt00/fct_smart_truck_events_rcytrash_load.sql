{{
    config(
        materialized='table',
    ) 
}}

select * from {{ source('datamart_operations', 'FCT_SMART_TRUCK_EVENTS_RCYTRASH_LOAD_VW') }}