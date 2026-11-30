{{
    config(
        alias="FCT_STAGE2_HIGH_ML_SAMPLE_TBL",
        materialized="incremental",
        incremental_strategy="append",
        pre_hook="Truncate table {{this}}",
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
    event_data as (
        select
            ml.event_id,
            e.event_date,
            -- E.CUST_ADDR,
            m_psv4.source_media_url psv4_source_media_url,
            m_psv5.source_media_url psv5_source_media_url,
            m_property6.source_media_url property6_source_media_url,
            m_property7.source_media_url property7_source_media_url
        from
            {{
                source(
                    "resiaddress_ods",
                    "ml_synthetic_route_complete_subscription",
                )
            }} ml
        join
            {{ source("3rdeye_ods", "events") }} e
            on e.eventid = ml.event_id
            and event_date
            between (select previous_week_date.from_date from previous_week_date) and (
                select previous_week_date.to_date from previous_week_date
            )
        left join
            (
                select eventid, camera_position, content_type, source_media_url
                from {{ source("3rdeye_ods", "events_media") }}
                where
                    camera_position in ('PSV')
                    and content_type = 'image/jpeg'
                    and audit_create_dtm
                    >= (select previous_week_date.from_date - 1 from previous_week_date)
                    and camera_id = '4'
            ) m_psv4
            on m_psv4.eventid = e.eventid
        left join
            (
                select eventid, camera_position, content_type, source_media_url
                from {{ source("3rdeye_ods", "events_media") }}
                where
                    camera_position in ('PSV')
                    and content_type = 'image/jpeg'
                    and audit_create_dtm
                    >= (select previous_week_date.from_date - 1 from previous_week_date)
                    and camera_id = '5'
            ) m_psv5
            on m_psv5.eventid = e.eventid
        left join
            (
                select eventid, camera_position, content_type, source_media_url
                from {{ source("3rdeye_ods", "events_media") }}
                where
                    camera_position in ('Property')
                    and content_type = 'image/jpeg'
                    and audit_create_dtm
                    >= (select previous_week_date.from_date - 1 from previous_week_date)
                    and camera_id = '6'
            ) m_property6
            on m_property6.eventid = e.eventid
        left join
            (
                select eventid, camera_position, content_type, source_media_url
                from {{ source("3rdeye_ods", "events_media") }}
                where
                    camera_position in ('Property')
                    and content_type = 'image/jpeg'
                    and audit_create_dtm
                    >= (select previous_week_date.from_date - 1 from previous_week_date)
                    and camera_id = '7'
            ) m_property7
            on m_property7.eventid = e.eventid
        where ml.aq_reduction_flag_s2 = 'HIGH'
    )
select *
from event_data sample(2000 rows)
