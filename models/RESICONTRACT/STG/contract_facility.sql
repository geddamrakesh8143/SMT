{{
    config(
        materialized="table"
    )
}}

with gis_ods_pricing_zones_omr as (
    select * from {{ source('ODS_GIS', 'PRICING_ZONES_OMR') }}
),

filtered_pricing_zones_omr as (
    select
        CONTRACT_ID 
    from gis_ods_pricing_zones_omr 
    where contract_id not in (
        '00-0000-00000000',
        'MA-0000-00000000',
        'MA-0000-0000000',
        'XX-XXXX-XXXXXXXX',
        'xx-xxxx-xxxxxxxx',
        'MA-2023-12345678',
        'MN-0000-00000000'
    )
    GROUP BY CONTRACT_ID
    having count(distinct fac_idu) > 1
)

select distinct
    pz.CONTRACT_ID,
    pz.FAC_IDU,
    pz.FAC_NM,
    pz.FAC_FACILITY_IDU,
    pz.FAC_FACILITY_NAME
from gis_ods_pricing_zones_omr pz
join filtered_pricing_zones_omr pzf
on pz.contract_id = pzf.contract_id
order by 1,2