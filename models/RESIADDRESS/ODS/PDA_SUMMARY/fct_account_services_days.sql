
{{
    config(
        materialized='table'
    )
}}

with resiaddress_ods_dim_cust_account_agg as (

    select * from {{ ref('dim_cust_account_agg_x') }} 
  
),

resiaddress_ods_fct_cust_account_services as (

    select * from {{ ref('fct_cust_account_services_x') }}   
)


select lcs.wml_id as wml_idx,
        lcs.PRICE_GROUPING,
        REPLACE(lcs.DATE_CANCELLED,'0001-01-01','9999-01-01') as DATE_CANCELLED,
        lcs.DATE_STARTED,
        CASE
            WHEN (replace(lcs.date_cancelled,'9999-01-01','0001-01-01') <= lcs.date_started)
                AND (
                        CONTAINS (lcs.status_code_6 || '-' || lcs.status_code_7 || '-' || lcs.status_code_8 || '-' || lcs.status_code_9 || '-' || lcs.status_code_10,'CO')
                        OR 
                        CONTAINS (lcs.status_code_6 || '-' || lcs.status_code_7 || '-' || lcs.status_code_8 || '-' || lcs.status_code_9 || '-' || lcs.status_code_10,'DB')
                    ) THEN 2 
            WHEN replace(lcs.date_cancelled,'9999-01-01','0001-01-01') <= lcs.date_started THEN 3
            WHEN lcs.AGRMT_STATUS_CD = 'PNDNGCAN' THEN 3
            ELSE 1
        END AS PDA_TYPE_DESC,
        lcs.LAST_MAS_NO,
        IFNULL(lcs.AGRMT_STATUS_CD,'') AS AGRMT_STATUS_CD,
        IFNULL(lcs.DIM_PRICING_CUST_CLASS_KEY,'') AS DIM_PRICING_CUST_CLASS_KEY,
        IFNULL(pas.SERVICE_DAYS,'') as SERVICE_DAYS,
        IFNULL(lcs.PARCEL_ZONE,'') AS ZONE_LAYER_NAME,
        IFNULL(lcs.routed_ind,'FALSE') AS routed_ind,
		IFNULL(lcs.LOB,'') AS LOB,
		IFNULL(lcs.SOURCE_NAME,'') AS PARCEL_BUSINESS,
        IFNULL(lcs.zone_id,'') as parcel_zone_id,
        lcs.OCCUPANCY_IDENTIFIER,
        lcs.dim_address_key,
        lcs.DIM_BASE_ADDR_KEY,
        lob_nm
    from resiaddress_ods_dim_cust_account_agg lcs
    LEFT JOIN  (select distinct WML_ID,CUSTOMER_UNIQUE_NO,SERVICE_DAYS FROM resiaddress_ods_fct_cust_account_services) pas
    ON lcs.WML_ID = pas.wml_id and lcs.LAST_MAS_NO = pas.CUSTOMER_UNIQUE_NO