{{
    config(
        materialized='table'
    )
}}


select a.eventid::STRING AS eventid,
        a.event_date::DATE AS event_date,
        a.arm_lift_datetime::DATETIME AS arm_lift_datetime,
        a.vehicle_no::STRING AS vehicle_no,
        a.vehicle_site::STRING AS vehicle_site,
        a.vehicle_lob::STRING AS vehicle_lob,
        a.schedule_id::STRING AS schedule_id,
        a.schedule_site::STRING AS schedule_site,
        a.ocs_route_material::STRING AS ocs_route_material,
        a.transactionid::STRING AS transactionid,
        a.material_category::STRING AS material_category,
        a.customer_unique_id::STRING AS customer_unique_id,
        a.lob::STRING AS lob,
        a.event_received_dtm::DATETIME AS event_received_dtm,
        a.camera_position_hopper::STRING AS camera_position_hopper,
        a.media_url_hopper::STRING AS media_url_hopper,
        a.source_media_url_hopper::STRING AS source_media_url_hopper,
        a.content_type_hopper::STRING AS content_type_hopper,
        a.camera_position_psv::STRING AS camera_position_psv,
        a.media_url_psv::STRING AS media_url_psv,
        a.source_media_url_psv::STRING AS source_media_url_psv,
        a.content_type_psv::STRING AS content_type_psv,
        a.Material_driven_hoc::STRING AS Material_driven_hoc
from {{ source('resiaddress_ods', 'E2E_REPORTING_MATERIAL_DRIVEN_HOC_VW') }} a


