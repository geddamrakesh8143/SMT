{{
    config(
        incremental_strategy='merge',
        materialized= 'incremental',
        unique_key = ["SITE_CD" ,"LOB_CD" ,"SUB_LOB_CD" ],
        merge_exclude_columns = ['AUDIT_CREATE_DTM'],
        post_hook = ["{{merge_st_site_config_using_audit_live()}}","{{stg_move_active_to_awaiting()}}","{{query_res_sclr_audit_before_digi()}}"]
    ) 
}}
SELECT
SITE_CD::VARCHAR(10) AS  SITE_CD,
SUB_LOB_CD::VARCHAR(10) AS SUB_LOB_CD,
SUB_LOB_NAME::VARCHAR(50) AS SUB_LOB_NAME,
LOB_CD::VARCHAR(10) AS LOB_CD,
LOB_NAME::VARCHAR(50) AS LOB_NAME,
MATERIAL_CATEGORY::VARCHAR(50) AS MATERIAL_CATEGORY,
ACTIVE_FLAG::VARCHAR(1) AS ACTIVE_FLAG,
OVERAGE_FLAG::VARCHAR(1) AS OVERAGE_FLAG,
CONTAM_FLAG::VARCHAR(1) AS CONTAM_FLAG,
BKLG_FLAG::VARCHAR(1) AS BKLG_FLAG,
FUNNEL_FLAG::VARCHAR(1) AS FUNNEL_FLAG,
AUDIT_FLAG::VARCHAR(1) AS AUDIT_FLAG,
CREW_OUT_FLAG::VARCHAR(1) AS CREW_OUT_FLAG,
DLY_VISUAL_AUDIT_FLAG::VARCHAR(1) AS DLY_VISUAL_AUDIT_FLAG,
AUDIT_CREATE_DTM,
AUDIT_MODIFY_DTM,
FROM {{source ('3rdeye_stg','st_site_sublob_material_config_load_vw')}}