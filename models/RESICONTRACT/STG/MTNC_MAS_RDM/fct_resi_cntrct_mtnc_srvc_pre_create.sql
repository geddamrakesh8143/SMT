{{
    config(
        materialized='table',
        alias='resi_cntrct_mtnc_srvc_pre_create'        
    )
}}

 WITH b_clean AS (
    SELECT DISTINCT
        ZONE_ID,
        split_part(wml_id, '_', 1) AS wml_part,
        TRIM(UPPER(MATERIAL_TYPES_NOT_IN_WASTE)) AS material_clean
    FROM {{ source('presentation_resiaddress', 'missing_franchise_accounts_vw') }}
),
a_clean AS (
    SELECT 
        *,
        split_part(wml_id, '_', 1) AS wml_part_clean,
        TRIM(UPPER(wastelevelcategory)) AS waste_cat_clean
    FROM {{ source('presentation_resiaddress', 'dim_customer_mas_srvc_vw_prd') }}
),
has_wml_match AS (
    SELECT DISTINCT
        ZONE_ID,
        wml_part
    FROM b_clean
),
final AS (
    SELECT 
        A.*,
        CASE 
            WHEN EXISTS (
                SELECT 1 FROM b_clean B 
                WHERE B.ZONE_ID = A.ZONE_ID 
                  AND B.wml_part = A.wml_part_clean
                  AND B.material_clean = A.waste_cat_clean
            ) THEN 'Y'
            WHEN NOT EXISTS (
                SELECT 1 FROM has_wml_match BW
                WHERE BW.ZONE_ID = A.ZONE_ID 
                  AND BW.wml_part = A.wml_part_clean
            ) THEN 'Y' 
            ELSE 'N' 
        END AS SERVICE_FLAG
    FROM a_clean A
)
SELECT 
MAINTAIN_TYPE,
PROCESS_DATE,
BATCH_ID,
ZONE_ID,
WML_ID,
SERVICEQTY,
MASSERVICECODE,
WASTELEVELCATEGORY,
ROUTE_NUM,
SERVICEDAY,
CNTRANK,
ROUTE_GROUP_NUM,
ROUT_GROUP_NUM_AGG,
OCCURS,
CNTROWNBY,
SEQUENCE_NUMBER,
SERVICE_FLAG,
    CASE 
        WHEN SERVICE_FLAG = 'Y' THEN 'Creating Services For Franchise Account'
        ELSE 'Services already available with Open Market Account '
    END AS SERVICE_FLAG_DESCRIPTION
FROM final