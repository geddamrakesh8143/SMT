{% macro merge_st_site_config_using_audit_live() %}
merge into {{ ref('ods_st_site_config') }} as target
using (
    select
        "DIM_ACTION",
        "SITE_CD",
        "LOB_CD",
        "LOB_NAME",
        "SMART_TRUCK_FLAG",
        "SMART_TRUCK_START_DATE",
        "DSG_FLAG",
        "DSG_START_DATE",
        "DSG_OPS_EXMPT_FLAG",
        "DSG_OPS_EXMPT_START_DATE",
        "AUDIT_FLAG",
        "AUDIT_START_DATE",
        "CREW_OUT_FLAG",
        "CREW_OUT_START_DATE",
        "SLVT_FLAG",
        "SLVT_START_DATE",
        "AUDIT_CREATE_DTM",
        "AUDIT_MODIFY_DTM"
    from {{ source("3rdeye_stg", "st_site_config_audit_live_load_vw") }}
) as input
on target."SITE_CD" = input."SITE_CD"
   and target."LOB_CD" = input."LOB_CD"

when matched then update set
    target."DSG_FLAG" = input."DSG_FLAG",
    target."DSG_START_DATE" = input."DSG_START_DATE",
    target."DSG_OPS_EXMPT_FLAG" = input."DSG_OPS_EXMPT_FLAG",
    target."DSG_OPS_EXMPT_START_DATE" = input."DSG_OPS_EXMPT_START_DATE",
    target."AUDIT_FLAG" = input."AUDIT_FLAG",
    target."AUDIT_START_DATE" = input."AUDIT_START_DATE",
    target."AUDIT_CREATE_DTM" = input."AUDIT_CREATE_DTM",
    target."AUDIT_MODIFY_DTM" = input."AUDIT_MODIFY_DTM"

when not matched then insert (
    "SITE_CD",
    "LOB_CD",
    "LOB_NAME",
    "SMART_TRUCK_FLAG",
    "SMART_TRUCK_START_DATE",
    "DSG_FLAG",
    "DSG_START_DATE",
    "DSG_OPS_EXMPT_FLAG",
    "DSG_OPS_EXMPT_START_DATE",
    "AUDIT_FLAG",
    "AUDIT_START_DATE",
    "CREW_OUT_FLAG",
    "CREW_OUT_START_DATE",
    "SLVT_FLAG",
    "SLVT_START_DATE",
    "AUDIT_CREATE_DTM",
    "AUDIT_MODIFY_DTM"
) values (
    input."SITE_CD",
    input."LOB_CD",
    input."LOB_NAME",
    input."SMART_TRUCK_FLAG",
    input."SMART_TRUCK_START_DATE",
    input."DSG_FLAG",
    input."DSG_START_DATE",
    input."DSG_OPS_EXMPT_FLAG",
    input."DSG_OPS_EXMPT_START_DATE",
    input."AUDIT_FLAG",
    input."AUDIT_START_DATE",
    input."CREW_OUT_FLAG",
    input."CREW_OUT_START_DATE",
    input."SLVT_FLAG",
    input."SLVT_START_DATE",
    input."AUDIT_CREATE_DTM",
    input."AUDIT_MODIFY_DTM"
)
{% endmacro %}
