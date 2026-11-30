{{
    config(
        alias="FCT_STAGE2_HIGH_ML_SAMPLE_vw",
        materialized="incremental",
        incremental_strategy="append",
    )
}}

with
    previous_week_date as (
        select min(dim_date_key) as from_date, max(dim_date_key) as to_date
        from
            {{
                source(
                    "presentation_common",
                    "dim_date_vw",
                )
            }}
        where
            yr_week_num_iso
            = to_char(current_date, 'YYYY')
            || lpad(weekofyear(current_date)::string, 2, '0')
            - 1
    ),
    s2 as (
        select *
        from
            (
                select *
                from
                    (
                        select
                            a.*,
                            ml.aq_reduction_flag_s2,
                            output_timestamp,
                            row_number() over (
                                partition by ml.event_id order by output_timestamp desc
                            ) rn
                        from
                            {{
                                source(
                                    "resiaddress_lnd",
                                    "ML_SYNTHETIC_ROUTE_COMPLETE_SUBSCRIPTION",
                                )
                            }} ml
                        join
                            {{ ref("fct_stage2_high_ml_sample_tbl") }} a
                            on a.event_id = ml.event_id
                    )
                where rn = 1
            )
        where
            aq_reduction_flag_s2 = 'HIGH'
            and to_date(output_timestamp)
            >= (select previous_week_date.from_date from previous_week_date)
            and to_date(output_timestamp)
            <= (select previous_week_date.to_date from previous_week_date)
    )
select
    s2.*,
    ev.vendor_media_page,
    cl_s.wml_id core_logic_wml,
    cl_s.id,
    cl.addr,
    cl.city,
    cl.state,
    cl.zip,
    cl.cnty_code,
    cl.std_addr,
    cl.std_city,
    cl.std_state,
    cl.std_zip,
    cl.quarter,
    cl.year,
    st_distance(
        st_makepoint(ev.longitude, ev.latitude), try_to_geography(cl_s.shape_wgs84)
    ) as truck_to_edge_dist_m
from s2  -- sample(2000 rows)
inner join {{ source("3rdeye_ods", "events") }} as ev on s2.event_id = ev.eventid
left join
    {{ source("corelogic_ods", "corelogic_shape_trans") }} as cl_s
    on st_dwithin(
        st_makepoint(ev.longitude, ev.latitude), try_to_geography(cl_s.shape_wgs84), 100  -- meters
    )
inner join
    {{ source("corelogic_ods", "corelogic") }} as cl
    on cl_s.wml_id = cl.wml_id
    and cl_s.id = cl.id
inner join previous_week_date dt
qualify
    row_number() over (partition by s2.event_id order by truck_to_edge_dist_m) <= 5
    and dt.from_date > (
        select
            nvl(
                date_trunc('WEEK', date(max(event_date))), '1900-01-01'
            ) as week_start_date
        from {{ this }}
    )
