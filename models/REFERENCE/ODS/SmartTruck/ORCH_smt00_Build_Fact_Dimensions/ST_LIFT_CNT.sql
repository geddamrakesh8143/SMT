{{ config(
    materialized='incremental',
    pre_hook = "{{truncate_table(this)}}",
    incremental_strategy = 'append'
    ) 
}}

WITH load_view AS (
    SELECT 
        SITE_CD
        ,RTE_DATE
        ,RTE_ID
        ,VEHICLE_NO
        ,PRSNL_ID
        ,DRIVER_NAME
        ,COLLECT_LOB_CD :: varchar(1) as COLLECT_LOB_CD
        ,COLLECT_LOB_NAME
        ,SUB_LOB_CD
        ,MATERIAL_CATEGORY
        ,TOTAL_LIFT_CNT
        ,EXTRA_LIFT_CNT
        ,DATA_ENTRY_RTE_FLG
        ,OVERAGE_FLAG
        ,CONTAM_FLAG
        ,IS_SMARTTRUCK
        ,IS_AUDITED
        ,BKLG_FLG
        ,FUNNEL_FLG
        ,LOAD_DTM

    FROM {{ source('reference_ods', 'ST_LIFT_CNT_SRC_VW') }}
)

SELECT * FROM load_view


