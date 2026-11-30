{{
    config(
        materialized='table'
    )
}}

with event_data as (

    select * from {{ ref('fct_st_90_day_resi_events') }}
),

corelogic_ods_corelogic_shape_trans as (
    
    select * from {{ source('corelogic_ods','corelogic_shape_trans') }}
),

parcel_data as (
    select
        cs.WML_ID,
        cs.ID,
        cs.first_feature_wkt as SHAPE_WKT,
        cs.first_feature_geo,
    from corelogic_ods_corelogic_shape_trans as cs
)

select
    pd.WML_ID,
    pd.ID,
    pd.SHAPE_WKT,
    ev.EVENT_DATE,
    sum(ev.countn) as event_count,
    event_count / 90 as daily_avg_events
from parcel_data pd
join event_data ev
on ST_WITHIN(ev.point_geo, pd.first_feature_geo)
group by
    pd.WML_ID,
    pd.ID,
    pd.SHAPE_WKT,
    ev.EVENT_DATE