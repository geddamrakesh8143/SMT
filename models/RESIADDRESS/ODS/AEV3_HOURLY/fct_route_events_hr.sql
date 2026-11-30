{{
    config(
        materialized='table'
    )
}}

with source as (

    select * from {{ source('datamart_operations', 'fct_route_events') }}

),

st_sublob_material_config as (

    select * from {{ ref('ODS_ST_SUBLOB_MATERIAL_CONFIG') }}

),

renamed as (

    select distinct
        TO_DATE(servc_dtm) as Service_Date,
        dim_org_site_key,
        route_num,
        dim_vehicle_key,
        dim_route_exec_status_key,
        evnt_start_dts,
        --material_category,
        CASE WHEN material_category IN ('ORGANIC','YARD WASTE ORGANIC','ORGANIC YARD WASTE') THEN 'YARD WASTE ORGANIC'
             ELSE material_category END as material_category,
        lob_cd,
        sub_lob_cd,
        sublob,
        lob_name
    from source  s
    left join st_sublob_material_config b
    on s.sublob = b.sub_lob_cd --and lob_name = 'RESIDENTIAL'
    where TO_DATE(servc_dtm) >= current_date()-7 and  mas_tkt_num IS NULL

)

select * from renamed