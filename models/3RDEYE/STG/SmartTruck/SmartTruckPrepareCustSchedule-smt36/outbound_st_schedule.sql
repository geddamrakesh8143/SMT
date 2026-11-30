{{
    config(
        pre_hook = ["Update {{ source('meta_data_monitor', 'JOB_RUN_DETAIL')|upper }} set JOB_STATUS_CODE='INPROGRESS' where JOB_NAME='ORCH_SMT36_010_LOAD'", '{{truncate_table(this)}}'],
        incremental_strategy = 'append'
    ) 
}}



{%- if execute %}
    {% set query %}
        select  
        {{source('meta_public','seq_mat_load_log')}} id
        , TO_TIMESTAMP_NTZ(current_timestamp) ts
        , TO_VARCHAR(current_timestamp, 'yyyymmdd' ) sf
        from dual
    {%endset %}
    {% set jv_audit_id = run_query(query).columns[0].values()[0] %}
{% else %}
    {%set jv_audit_id = ''%}
{% endif -%}

with cte as (
SELECT
 OUTBOUND_ST_SCHEDULE_PKEY
,SCHEDULE_ID
,SITE_ID
,START_DATETIME
,VIN
,ROUTEID
,TRUCKID
,COLLECTION
,MATERIALCATEGORY
,STOPID
,CUSTOMER_SITE_ID
,REJECT_FLG
,REJECT_RSN
,'{{jv_audit_id}}' as AUDIT_ID
FROM {{ source('3rdeye_ods','smart_truck_outbound_schedule_load_c') }}

union all

SELECT
 OUTBOUND_ST_SCHEDULE_PKEY
,SCHEDULE_ID
,SITE_ID
,START_DATETIME
,VIN
,ROUTEID
,TRUCKID
,COLLECTION
,MATERIALCATEGORY
,STOPID
,CUSTOMER_SITE_ID
,REJECT_FLG
,REJECT_RSN
,'{{jv_audit_id}}' as AUDIT_ID
FROM {{ source('3rdeye_ods','smart_truck_outbound_schedule_load_r') }}
)

select

OUTBOUND_ST_SCHEDULE_PKEY::VARCHAR(100) as OUTBOUND_ST_SCHEDULE_PKEY ,
SCHEDULE_ID::NUMBER(38,0) as SCHEDULE_ID ,
SITE_ID::VARCHAR(6) as SITE_ID ,
START_DATETIME ,
VIN::VARCHAR(100) as VIN ,
ROUTEID ,
TRUCKID ,
COLLECTION ,
MATERIALCATEGORY::VARCHAR(40) as MATERIALCATEGORY ,
STOPID::VARCHAR(100) as STOPID ,
CUSTOMER_SITE_ID::VARCHAR(6) as CUSTOMER_SITE_ID ,
REJECT_FLG ,
REJECT_RSN::VARCHAR(255) as REJECT_RSN ,
AUDIT_ID::NUMBER(38,0) as AUDIT_ID ,

from cte