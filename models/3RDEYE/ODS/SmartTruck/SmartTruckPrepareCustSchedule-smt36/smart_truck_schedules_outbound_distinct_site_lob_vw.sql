{{
    config(
        materialized='view',
        pre_hook = "{{truncate_s3_folder('s3://'~var('smart_3rdeye_bkt')~'/schedule/')}}",
        post_hook = ['{{orch_smt36_020_schedules_outbound()}}', '{{move_smarttruck_schedules_to_archive()}}']
    ) 
}}

select distinct SITE_ID,COLLECTION from 
{{ ref('outbound_st_schedule') }} order by COLLECTION

