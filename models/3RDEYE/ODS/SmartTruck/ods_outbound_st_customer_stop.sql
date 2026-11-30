{{
    config(
        incremental_strategy="merge",
        unique_key=["OUTBOUND_ST_CUSTOMER_STOP_PKEY"],
        alias = 'outbound_st_customer_stop',
        post_hook= "update {{source('meta_data_monitor', 'JOB_RUN_DETAIL')}} set JOB_STATUS_CODE='COMPLETED' where JOB_NAME='SMARTTRUCK_CUSTOMER_STOPS';",
    )
}}

select
    outbound_st_customer_stop_pkey,
    site_id,
    customer_unique_no,
    library_nm,
    compny,
    customer,
    contserial,
    latitude,
    longitude,
    customer_name,
    address_line_1,
    address_line_2,
    house_number,
    city,
    state,
    zipcode,
    service_code,
    service_unique_id,
    eqdesc,
    material_category,
    service_quantity,
    service_desc,
    lob,
    create_dtm,
    modify_dtm,
    delete_dtm,
    iud_action,
    load_view_type,
    to_number(to_char(current_timestamp(), 'YYYYMMDDHH24')) as audit_id
from {{ ref("outbound_st_customer_stop") }}
