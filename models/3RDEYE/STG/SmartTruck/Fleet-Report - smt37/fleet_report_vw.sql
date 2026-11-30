{{
    config(
        post_hook="{{orch_smt37_000_fleet_report(this)}}",
        materialized="view",
    )
}}
select
    vv."vehicle_name",
    vv."bodyMake",
    vv."bodyModel",
    vv."bodyYear",
    vv."chassisYear",
    vv."bodyType",
    vv."vin",
    vv."latestVin",
    vv."createdAt",
    vv."division_name",
    vv."DTC",
    vv."latitude",
    vv."longitude",
    vv."alert_dtc",
    vv."alert_triggered",
    vv."alert_name",
    vv."job_code",
    tt.writeup as "writeup"
from
    {{ source("reference_ods", "st_fleet_health_writeup") }} tt,
    {{ source("3rdeye_stg", "fleet_report_vw_src") }} vv
where upper(tt.job_code) = vv."job_code"
