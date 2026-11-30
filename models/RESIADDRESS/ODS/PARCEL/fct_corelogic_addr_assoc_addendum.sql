{{
    config(
        materialized='table'
    )
}}

with 

corelogic_ods_corelogic as (
    select * from {{ source('corelogic_ods','corelogic') }}
),

corelogic_ods_corelogic_shape_trans as (
    select * from {{ source('corelogic_ods','corelogic_shape_trans') }}
),

resiaddress_ods_fct_armlifts_within_parcel as (
    select * from {{ ref('fct_armlifts_within_parcel') }}
),

corelogic_addr_assoc_wkt as (
    select distinct
        a.WML_ID,
        a.APN,
        a.APN2,
        a.ID,
        a.QUAD_ID,
        a.QUARTER,
        a.YEAR,
        a.STD_ADDR,
        a.STD_CITY,
        a.STD_STATE,
        a.STD_ZIP,
        b.first_feature_wkt AS SHAPE_WKT,
        b.SHAPE_POINT_CNT
    FROM corelogic_ods_corelogic as a
    JOIN corelogic_ods_corelogic_shape_trans b
    ON a.id = b.id
),


shape_count as (
    select
        FIRST_FEATURE_WKT as SHAPE_WKT,
        count(*) as countn
    from CORELOGIC_ODS_CORELOGIC_SHAPE_TRANS
    group by SHAPE_WKT
),
    
armlift_daily_agg as (
    select
        WML_ID,
        ID,
        avg(event_count)      as armlifts_avg,
        max(event_count)      as armlifts_max,
        stddev(event_count)   as armlifts_sd,
        sum(event_count)      as armlifts_sum_90d,
        sum(event_count) / 90 as armlifts_daily_avg
    from resiaddress_ods_fct_armlifts_within_parcel
    group by
        WML_ID,
        ID
)

select
    a.WML_ID,
    a.APN,
    a.APN2,
    a.ID,
    a.QUAD_ID,
    a.QUARTER,
    a.YEAR,
    a.STD_ADDR,
    a.STD_CITY,
    a.STD_STATE,
    a.STD_ZIP,
    DIV0(
        (4 * PI() * ST_AREA(TO_GEOGRAPHY(a.SHAPE_WKT, TRUE))),
        (SQUARE(ST_PERIMETER(TO_GEOGRAPHY(a.SHAPE_WKT, TRUE))))
    ) as COMPACTNESS_RATIO,
    shape_count.countn                                           as same_parcel_count,
    ZEROIFNULL(al.armlifts_avg)                                  as armlift_avg,
    ZEROIFNULL(al.armlifts_max)                                  as armlift_max,
    ZEROIFNULL(al.armlifts_sd)                                   as armlift_sd,
    ZEROIFNULL(al.armlifts_daily_avg)                            as armlift_daily_avg,
    st_isvalid(TO_GEOGRAPHY(a.SHAPE_WKT, TRUE))                  as is_valid,
    iff(armlift_max > 5, 1, 0) as high_event_parcel,
    iff(SAME_PARCEL_COUNT >= 5, 1, 0) as multi_addr_parcel,
    iff(COMPACTNESS_RATIO < 0.2, 1, 0) as non_compact_parcel,
    iff(is_valid=0, 1, 0) as invalid_shape,
    iff((high_event_parcel=1) AND (non_compact_parcel=1), 1, 0) as street_network_parcel,
    iff(high_event_parcel=1 OR multi_addr_parcel=1, 1, 0) as mega_parcel
from corelogic_addr_assoc_wkt as a
left join shape_count
on shape_count.SHAPE_WKT = a.SHAPE_WKT
left join armlift_daily_agg as al
on al.ID = a.ID
WHERE UPPER(trim(split_part(a.shape_wkt,'(',1))) in ('POLYGON','MULTIPOLYGON')