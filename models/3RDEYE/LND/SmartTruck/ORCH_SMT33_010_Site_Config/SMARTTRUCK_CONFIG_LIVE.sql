{{ config(
    materialized='incremental',
    incremental_strategy = 'append',
    pre_hook = ["{{smarttruck_config_live_pre_hook()}}", "{{set_audit_info()}}"],
    post_hook = "{{trans_smt33_030_bkp()}}"
    
    ) 
}}

WITH data_cte AS (
    select "SITE_CD", "LOB_CD", "AUDIT_ID", "AUDIT_DATE", "REQUEST_TYPE", "REAR_LOAD_CONFIG" from 
    (
    SELECT 
        "mn"."SITE_CD" AS "SITE_CD", 
        "mn"."LOB_CD" AS "LOB_CD", 
        "ch03"."AUDIT_ID" AS "AUDIT_ID", 
        "ch03"."AUDIT_DATE" AS "AUDIT_DATE", 
        "ch03"."REQUEST_TYPE" AS "REQUEST_TYPE" ,
        NULL AS "REAR_LOAD_CONFIG"
    FROM 
    ((
        SELECT 
            "SITE_CD", 
            "LOB_CD" 
        FROM  {{ source("3rdeye_stg", "smarttruck_config_slvt_live") }})) AS "mn" 
        INNER JOIN 
        ((SELECT 
            "AUDIT_ID", 
            "AUDIT_DATE", 
            "REQUEST_TYPE" 
        FROM 
        (SELECT 
            CAST($JV_AUDIT_ID AS NUMBER(9, 0)) AS "AUDIT_ID", 
            CAST($JV_AUDIT_LOAD_DTM::varchar AS TIMESTAMP) AS "AUDIT_DATE", 
            CAST('SLVT' AS VARCHAR(20)) AS "REQUEST_TYPE"))) AS "ch03" 
        ON 1=1)

UNION ALL

    select "SITE_CD", "LOB_CD", "AUDIT_ID", "AUDIT_DATE", "REQUEST_TYPE", "REAR_LOAD_CONFIG" from 
    (
        select
            "SITE_CD" as "SITE_CD",
            "LOB_CD" as "LOB_CD",
            "AUDIT_ID" as "AUDIT_ID",
            "AUDIT_DATE" as "AUDIT_DATE",
            "REQUEST_TYPE" as "REQUEST_TYPE",
            NULL AS "REAR_LOAD_CONFIG"
        from 
        (
            SELECT 
                "mn"."SITE_CD" AS "SITE_CD", 
                "mn"."LOB_CD" AS "LOB_CD", 
                "ch03"."AUDIT_ID" AS "AUDIT_ID", 
                "ch03"."AUDIT_DATE" AS "AUDIT_DATE", 
                "ch03"."REQUEST_TYPE" AS "REQUEST_TYPE" 
            FROM 
            ((
                SELECT 
                    "SITE_CD", 
                    "LOB_CD" 
                    FROM {{source("3rdeye_stg","smarttruck_config_audit_live")}}
            )) AS "mn" 
                        INNER JOIN 
                        ((SELECT 
                    "AUDIT_ID", 
                    "AUDIT_DATE", 
                    "REQUEST_TYPE" 
                    FROM (SELECT 
                            CAST($JV_AUDIT_ID AS NUMBER(9, 0)) AS "AUDIT_ID", 
                            CAST($JV_AUDIT_LOAD_DTM::varchar AS TIMESTAMP) AS "AUDIT_DATE", 
                            CAST('AUDIT' AS VARCHAR(20)) AS "REQUEST_TYPE"))) AS "ch03" 
                        ON 1=1))


UNION  ALL 

    select "SITE_CD", "LOB_CD", "AUDIT_ID", "AUDIT_DATE", "REQUEST_TYPE", "REAR_LOAD_CONFIG" from 
    (
        select
            "SITE_CD" as "SITE_CD",
            "LOB_CD" as "LOB_CD",
            "AUDIT_ID" as "AUDIT_ID",
            "AUDIT_DATE" as "AUDIT_DATE",
            "REQUEST_TYPE" as "REQUEST_TYPE",
            "REAR_LOAD_CONFIG" as "REAR_LOAD_CONFIG"
        from 
        (
            SELECT 
                "mn"."SITE_CD" AS "SITE_CD", 
                "mn"."LOB_CD" AS "LOB_CD", 
                "ch03"."AUDIT_ID" AS "AUDIT_ID", 
                "ch03"."AUDIT_DATE" AS "AUDIT_DATE", 
                "ch03"."DIGITAL_LIVE" AS "REQUEST_TYPE", 
                "mn"."REAR_LOAD_CONFIG" AS "REAR_LOAD_CONFIG" 
                FROM ((
                    SELECT 
                        "SITE_CD", 
                        "LOB_CD", 
                        "REAR_LOAD_CONFIG" 
                FROM {{source("3rdeye_stg", "smarttruck_config_digital_live")}}
                )) AS "mn" 
                    INNER JOIN 
                    ((
                    SELECT 
                        "AUDIT_ID", 
                        "AUDIT_DATE", 
                        "DIGITAL_LIVE" 
                FROM (SELECT 
                        CAST($JV_AUDIT_ID AS NUMBER(9, 0)) AS "AUDIT_ID", 
                        CAST($JV_AUDIT_LOAD_DTM::varchar AS TIMESTAMP) AS "AUDIT_DATE", 
                        CAST('DIGITAL' AS VARCHAR(20)) AS "DIGITAL_LIVE"))) AS "ch03" 
                    ON 1=1))
 
)
SELECT * FROM data_cte