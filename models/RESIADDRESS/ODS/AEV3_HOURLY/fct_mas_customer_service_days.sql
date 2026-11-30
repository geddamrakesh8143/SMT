
{{
    config(
        materialized='table' 
    )
}}

WITH datamart_data_services_cust_agrmt as
(
    select * from {{ source('datamart_data_services', 'cust_agrmt') }}
),

datamart_data_services_cust_agrmt_srvc_line_item as
(
    select * from {{ source('datamart_data_services', 'cust_agrmt_srvc_line_item') }}
),

presentation_common_dim_cust_agrmt_vw as 
(
    select * from {{ source('presentation_common', 'dim_cust_agrmt_vw') }}
),

mas_ods_artservc as 
(
    select * from {{ source('mas_ods', 'artservc') }}
),

mas_ods_ar_route as 
(
    select * from {{ source('mas_ods', 'ar_route') }}
)

SELECT DISTINCT b.customer_unique_no
    ,b.mas_svc_cd
    ,IFNULL(day_of,'MISC') AS day
    ,a.svroutnumb,
    ENT_MATRL_NM,
    case when ENT_MATRL_CD = 'MSRE' THEN 'MSW'
         when ENT_MATRL_CD IN  ('RECY','RECYM') THEN 'RECYCLABLE'
         when ENT_MATRL_CD IN ('GWYM','OFWS') THEN 'YARD WASTE ORGANIC'
         --when ENT_MATRL_CD = 'OFWS' THEN 'ORGANIC' --> we are treating YARD WASTE AND ORGANIC AS one
    else ENT_MATRL_CD end as waste_type_desc
FROM (
    SELECT DISTINCT c.cust_agrmt_unique_num as customer_unique_no
        ,cav.mas_company_cd
        ,cav.mas_cust_num
        ,cav.mas_library_name
        ,cav.price_group_desc
        ,ENTPRS_MATERIAL_CD as ent_matrl_cd
        ,ENTPRS_MATERIAL_NAME as ENT_MATRL_NM
        ,b.MAS_SRVC_CD as mas_svc_cd
    FROM datamart_data_services_cust_agrmt c
    JOIN datamart_data_services_cust_agrmt_srvc_line_item b ON c.cust_agrmt_unique_num = b.cust_agrmt_unique_num    
        AND ENT_SRVC_SUB_CTGRY_CD IS NOT NULL
        AND LINE_ITEM_STATUS_CD = 'ACTIVE'
    JOIN presentation_common_dim_cust_agrmt_vw cav ON cav.CUST_AGRMT_UNIQUE_NUM = c.cust_agrmt_unique_num
        AND cav.agrmt_status_cd = 'ACTIVE'
    WHERE c.MAS_CUST_TYPE_CD = 'R'
        AND c.AGRMT_STATUS_CD <> 'INACTIVE'
    ) b
JOIN mas_ods_artservc a ON b.mas_company_cd = a.compny
    AND b.mas_cust_num = a.customer_
    AND b.mas_library_name = a.library
    AND b.mas_svc_cd = a.svcode
LEFT JOIN (
            SELECT * FROM mas_ods_ar_route 
            QUALIFY ROW_NUMBER() OVER(PARTITION BY library ,routnumber ORDER BY SITEID )=1
            )ar ON b.mas_library_name = ar.library
    AND ar.routnumber = a.svroutnumb