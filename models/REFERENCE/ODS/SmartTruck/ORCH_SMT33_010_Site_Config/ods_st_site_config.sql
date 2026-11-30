{{
    config(
        incremental_strategy='merge',
        materialized= 'incremental',
        unique_key = ["SITE_CD" ,"LOB_CD" ],
        merge_exclude_columns = ['SITE_CD', 'LOB_CD', 'LOB_NAME', 'SMART_TRUCK_FLAG', 'SMART_TRUCK_START_DATE', 'DSG_FLAG', 'DSG_START_DATE', 'DSG_OPS_EXMPT_FLAG', 'DSG_OPS_EXMPT_START_DATE', 'AUDIT_FLAG', 'AUDIT_START_DATE', 'CREW_OUT_FLAG', 'CREW_OUT_START_DATE'],
        alias = 'ST_SITE_CONFIG',
        post_hook = "{{merge_st_site_config_using_digi()}}"
    ) 
}}
SELECT
SITE_CD,
LOB_CD::VARCHAR(10) AS LOB_CD,
LOB_NAME::VARCHAR(50) AS LOB_NAME,
SMART_TRUCK_FLAG,
SMART_TRUCK_START_DATE,
DSG_FLAG,
DSG_START_DATE,
DSG_OPS_EXMPT_FLAG,
DSG_OPS_EXMPT_START_DATE,
AUDIT_FLAG,
AUDIT_START_DATE,
CREW_OUT_FLAG,
CREW_OUT_START_DATE,
SLVT_FLAG,
SLVT_START_DATE,
AUDIT_CREATE_DTM,
AUDIT_MODIFY_DTM
FROM {{source ('3rdeye_stg','st_site_config_slvt_load_vw')}}