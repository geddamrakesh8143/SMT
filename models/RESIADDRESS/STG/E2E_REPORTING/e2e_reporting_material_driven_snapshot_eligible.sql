{{
    config(
        materialized='table'
    )
}}

select eventid::STRING AS eventid,
        event_date::DATE AS event_date,
        arm_lift_datetime::DATETIME AS arm_lift_datetime,
        vehicle_no::STRING AS vehicle_no,
        vehicle_site::STRING AS vehicle_site,
        vehicle_lob::STRING AS vehicle_lob,
        schedule_id::STRING AS schedule_id,
        schedule_site::STRING AS schedule_site,
        ocs_route_material::STRING AS ocs_route_material,
        transactionid::STRING AS transactionid,
        material_category::STRING AS material_category,
        customer_unique_id::STRING AS customer_unique_id,
        lob::STRING AS lob,
        event_received_dtm::DATETIME AS event_received_dtm,
        camera_position_hopper::STRING AS camera_position_hopper,
        media_url_hopper::STRING AS media_url_hopper,
        source_media_url_hopper::STRING AS source_media_url_hopper,
        content_type_hopper::STRING AS content_type_hopper,
        camera_position_psv::STRING AS camera_position_psv,
        media_url_psv::STRING AS media_url_psv,
        source_media_url_psv::STRING AS source_media_url_psv,
        content_type_psv::STRING AS content_type_psv,
        thirdeye_record_send_status::STRING AS thirdeye_record_send_status,
        thirdeye_eventCategory_status::STRING AS thirdeye_eventCategory_status,
        thirdeye_to_snowflake_event_drop_flag::STRING AS thirdeye_to_snowflake_event_drop_flag,
        thirdeye_to_stcore_event_drop_flag::STRING AS thirdeye_to_stcore_event_drop_flag,
        wm_eligible::STRING AS wm_eligible,
        Material_driven_hoc::STRING AS Material_driven_hoc, 
        hoc_code::STRING AS hoc_code,
        material_driven_hoc_include_exclude_reason::STRING AS material_driven_hoc_include_exclude_reason,
        is_material_driven_hoc_stamp_eligible::STRING AS is_material_driven_hoc_stamp_eligible, 
        st_core_to_stamp_hoc_drop_flag::STRING AS st_core_to_stamp_hoc_drop_flag,
        st_core_to_stamp_exclude_drop_flag::STRING AS st_core_to_stamp_exclude_drop_flag,
        stamp_audit_status::STRING AS stamp_audit_status,
        stamp_exclude_reason::STRING AS stamp_exclude_reason
from {{ source('resiaddress_ods', 'E2E_REPORTING_MATERIAL_DRIVEN_SNAPSHOT_ELIGIBLE_VW') }} a

