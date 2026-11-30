{{
    config(
        materialized='table',
    ) 
}}

select * from {{ source('datamart_operations', 'FCT_SMART_TRUCK_EVENTS_CONTAMINATION_LOAD_VW') }}