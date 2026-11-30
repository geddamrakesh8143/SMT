{{
    config(
        materialized='view',
        pre_hook = "{{truncate_s3_folder('s3://'~var('smart_3rdeye_bkt')~'/stops/')}}",
        post_hook = "{{py_del_cnt()}}"

    ) 
}}

select distinct SITE_ID,LOB from 
{{ ref('outbound_st_customer_stop') }}  order by LOB

