{{
    config(
        materialized='table',
    ) 
}}

select * from {{ source('datamart_operations', 'FCT_SMART_TRUCK_EVENTS_OVERAGES_LOAD_VW') }}