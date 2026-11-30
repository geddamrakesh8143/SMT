{{
    config(
        materialized="table",
        schema="ODS",
        database=env_var("DBT_DOMAIN") ~ "_REFERENCE",
    )
}}

-- This recreates the ODS table on each dbt run
select
    zone_id,
    material_type,
    split(replace(service_cd_arr, '''', ''), ',') as service_cd_arr
from {{ env_var("DBT_DOMAIN") }}_reference.stg.dim_mas_customer_material_type
