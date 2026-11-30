{{
    config(
        materialized='table'
    )
}}


with

resiaddress_stg_parcel_container_edge as (
    select * from {{ source('resiaddress_stg','parcel_container_edge') }}
),

resicontract_ods_corelogic_smarty_address_vw as (
    select * from {{ source('resicontract_ods','corelogic_smarty_address_vw') }}
),

corelogic_mega_parcel as (
    select * from {{ ref('fct_corelogic_addr_assoc_addendum') }}
    where mega_parcel = 1
)

SELECT
    pce.PARCEL_WML_ID WML_ID,
    sa.dim_address_key,
    pce.parcel_lat parcel_centroid_lat,
    pce.parcel_lon parcel_centroid_lon,
    sa.standard_address
from resiaddress_stg_parcel_container_edge pce
join corelogic_mega_parcel mp
on mp.id = pce.parcel_id
left join resicontract_ods_corelogic_smarty_address_vw sa
on pce.parcel_wml_id = sa.wml_id
and UPPER(TRIM(SPLIT_PART(sa.ORIGINAL_ADDRESS,',',1))) = UPPER(COALESCE(NULLIF(TRIM(pce.PARCEL_STD_ADDR),''),TRIM(pce.PARCEL_ADDR),''))
where pce.PARCEL_WML_ID is not null
and pce.PARCEL_LAT is not null
and pce.PARCEL_LON is not null
qualify row_number() over (
    partition by pce.parcel_wml_id
    order by pce.parcel_wml_id
) = 1