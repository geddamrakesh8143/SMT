{{
    config(
        materialized='view',
        view_type = 'Standard',
        type = 'create view',
        post_hook = '{{generate_s3_unload_smt36_views()}}'
    ) 
}}

select distinct SITE_CD,CUS_ID from 
{{ source('3rdeye_stg','fct_smart_truck_outbound_slvt_cust_container_vw') }} 