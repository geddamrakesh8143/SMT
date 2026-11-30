{{
    config(
        materialized='table',       
    )
}}

select * from {{ source('3rdeye_stg', 'pda_customer_conversions_vw') }}