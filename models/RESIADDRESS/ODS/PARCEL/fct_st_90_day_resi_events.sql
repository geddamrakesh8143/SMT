with x3rdeye_ods_events as (

    select * from {{ source('3rdeye_ods', 'events') }}
)

select
    event_date,
    st_point(longitude,latitude) point_geo,
    1 as countn
from x3rdeye_ods_events
where EVENT_DATE > CURRENT_DATE - 90
AND VEHICLE_LOB = 'Residential'