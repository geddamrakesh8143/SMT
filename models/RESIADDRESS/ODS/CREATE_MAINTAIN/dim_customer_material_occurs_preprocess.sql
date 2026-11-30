{{
    config(
        materialized='table'
    )
}}

select * from {{ source('resiaddress_ods', 'dim_customer_material_occurs_vw') }}