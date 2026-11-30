{{
    config(
        materialized='table',
    ) 
}}

select * from {{ source('datamart_operations', 'FCT_SMART_TRUCK_EVENTS_NAACCTRCY_LOAD_VW') }}