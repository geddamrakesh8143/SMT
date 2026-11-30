{{
    config(
        incremental_strategy='append',
        alias = 'outbound_st_schedule',
        post_hook =  "Update {{ source('meta_data_monitor', 'JOB_RUN_DETAIL')|upper }} set JOB_STATUS_CODE='COMPLETED' where JOB_NAME='ORCH_SMT36_010_LOAD'" 
    ) 
}}
 
SELECT
OUTBOUND_ST_SCHEDULE_PKEY,
SCHEDULE_ID,
SITE_ID,
START_DATETIME,
VIN,
ROUTEID,
TRUCKID,
COLLECTION,
MATERIALCATEGORY,
STOPID,
CUSTOMER_SITE_ID,
REJECT_FLG,
REJECT_RSN,
AUDIT_ID,
FROM {{ ref('outbound_st_schedule') }}