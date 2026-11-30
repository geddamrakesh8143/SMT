{{
    config(
        materialized='table'
    )
}}

with resiaddress_ods_fct_account_services_days as (

    select * from  {{ ref('fct_account_services_days') }}  
),

resiaddress_ods_fct_aev3_st_serviced_cust_agg as (

    select * from {{ ref('fct_aev3_st_serviced_cust_agg') }}

),

prd_resiaddress_ods_address_master_cleansed as (

    select * from {{ source('resiaddress_ods', 'address_master_cleansed') }}

),

prd_resicontract_ods_pda_corelogic as (

    select * from {{ ref('ODS_PDA_CORELOGIC') }}

),

resiaddress_ods_parcel_zone as (

    select * from {{ ref('ODS_PARCEL_ZONE') }}
)

SELECT ADDRESS,
       ADDRESS_NUMBER,
       STREET_NAME_PRE_DIRECTIONAL,
       STREET_NAME,
       STREET_NAME_POST_TYPE,
       OCCUPANCY_TYPE,
       OCCUPANCY_IDENTIFIER,
       CITY,
       STATE_NAME,
       ZIP_CODE,
       SERVICE_LON,
       SERVICE_LAT,
       ZONE_ID,
       LOB,
       SUMMARY,
       RESIDENTIAL_DELIVERY_CD,
       DELIVERY_POINT_VALIDATION_CD,
       USPS_ACTIVE,
       CONFIDENCE_FLAG,
       WML_ID,
       PRICE_GROUPING,
       LAST_MAS_NO,
       AGRMT_STATUS_CD,
       DIM_PRICING_CUST_CLASS_KEY,
       SERVICE_DAYS,
       ZONE_LAYER_NAME,
       PDA_TYPE_DESC,
       ROUTE_EXECUTION_DATE,
	   ROUTE_TYPE,
	   media_url,
	   arm_lift_datetime,
	   OCS_ROUTE_MATERIAL,
       Account_Cancel_date,
       Account_Create_date,
	   PARCEL_BUSINESS,
       DIM_ADDRESS_KEY,
       DIM_BASE_ADDR_KEY,
       LOB_NM
    FROM 
(
SELECT DISTINCT IFNULL(amc.STANDARD_ADDRESS ,'') AS ADDRESS,
	IFNULL(amc.ADDRESS_NUMBER,'') as ADDRESS_NUMBER,
	IFNULL(amc.STREET_NAME_PRE_DIRECTIONAL,'') AS STREET_NAME_PRE_DIRECTIONAL,
	IFNULL(amc.STREET_NAME,'') AS STREET_NAME,
	IFNULL(amc.STREET_NAME_POST_TYPE,'') AS STREET_NAME_POST_TYPE,
	IFNULL(amc.OCCUPANCY_TYPE,'') AS OCCUPANCY_TYPE,
	IFNULL(amc.OCCUPANCY_IDENTIFIER,'') AS OCCUPANCY_IDENTIFIER,
	IFNULL(amc.PLACE_NAME,'') AS CITY,
	IFNULL(amc.STATE_NAME,'') AS STATE_NAME,
	IFNULL(amc.ZIP_CODE,'') AS ZIP_CODE,
	LONGITUDE AS SERVICE_LON,
	LATITUDE AS SERVICE_LAT,
	pz.zone_id as ZONE_ID,
    IFNULL(st.LOB,'') AS LOB,
	amc.SUMMARY,
	amc.RESIDENTIAL_DELIVERY_CD,
	amc.DELIVERY_POINT_VALIDATION_CD,
	amc.USPS_ACTIVE,
    '' as CONFIDENCE_FLAG,
	amc.source_id as wml_id,
	st.PRICE_GROUPING AS PRICE_GROUPING,
	IFNULL(st.LAST_MAS_NO::STRING,'0') as LAST_MAS_NO,
	IFNULL(st.AGRMT_STATUS_CD,'') AS AGRMT_STATUS_CD,
	IFNULL(st.DIM_PRICING_CUST_CLASS_KEY,'') AS DIM_PRICING_CUST_CLASS_KEY,
	st.SERVICE_DAYS,
    case when pz.ZONE_LAYER_NAME IN ('PRICING_OMR','SOS_OMR','OPEN MARKET','SOS_OTHER','HOA') THEN 'OPEN MARKET' 
    ELSE IFNULL(pz.ZONE_LAYER_NAME,'') END AS ZONE_LAYER_NAME,
	CASE WHEN IFNULL(st.DIM_PRICING_CUST_CLASS_KEY,'') = case when pz.ZONE_LAYER_NAME IN ('PRICING_OMR','SOS_OMR','SOS_OTHER','OPEN MARKET','HOA') THEN 'OPEN MARKET' 
                                                       ELSE IFNULL(pz.ZONE_LAYER_NAME,'') END
            THEN 
                    CASE 
                        WHEN  st.date_cancelled IS NOT NULL AND st.date_cancelled >= current_date  AND IFNULL(st.ROUTED_IND,'FALSE') = 'TRUE' AND MAX(st.PDA_TYPE_DESC) = 3 THEN  'Active Not Serviced Routed' 
                        WHEN  st.date_cancelled IS NOT NULL AND st.date_cancelled >= current_date AND IFNULL(st.ROUTED_IND,'FALSE') = 'TRUE' AND MAX(st.PDA_TYPE_DESC) = 2 THEN  'Active Cutoff/Active Written off Not Serviced Routed' 
                        WHEN  st.date_cancelled IS NOT NULL AND st.date_cancelled >= current_date AND IFNULL(st.ROUTED_IND,'FALSE') = 'TRUE' AND MAX(st.PDA_TYPE_DESC) = 1 THEN  'Suspect Not Serviced' 
                        WHEN  st.date_cancelled IS NOT NULL AND st.date_cancelled >= current_date AND IFNULL(st.ROUTED_IND,'FALSE') = 'FALSE' AND MAX(st.PDA_TYPE_DESC) = 3 THEN  'Active Not Serviced Not Routed' 
                        WHEN  st.date_cancelled IS NOT NULL AND st.date_cancelled >= current_date AND IFNULL(st.ROUTED_IND,'FALSE') = 'FALSE' AND MAX(st.PDA_TYPE_DESC) = 2 THEN  'Active Cutoff/Active Written off Not Serviced Not Routed' 
                        WHEN  st.date_cancelled IS NOT NULL AND st.date_cancelled >= current_date AND IFNULL(st.ROUTED_IND,'FALSE') = 'FALSE' AND MAX(st.PDA_TYPE_DESC) = 1 THEN  'Suspect Not Serviced' 
                        ELSE 'Suspect Not Serviced' END 
            ELSE 'Suspect Not Serviced' END AS PDA_TYPE_DESC,		
	'' AS ROUTE_EXECUTION_DATE,
	'' AS ROUTE_TYPE,
	'' AS media_url,
	'' AS arm_lift_datetime,
	'' AS OCS_ROUTE_MATERIAL,
    IFNULL(st.date_cancelled::STRING,'') AS Account_Cancel_date, 
    IFNULL(st.date_started::STRING,'') AS Account_Create_date,
    st.PARCEL_BUSINESS,
    amc.DIM_ADDRESS_KEY,
    amc.DIM_BASE_ADDR_KEY,
    st.LOB_NM
    from PRD_RESIADDRESS_ODS_ADDRESS_MASTER_CLEANSED amc
    JOIN  (
            SELECT WML_ID,ZONE_ID,LONGITUDE,LATITUDE FROM PRD_RESICONTRACT_ODS_PDA_CORELOGIC
            QUALIFY ROW_NUMBER() OVER(PARTITION BY WML_ID ORDER BY WML_ID) = 1
          ) pc on pc.wml_id = amc.source_id
    LEFT JOIN resiaddress_ods_parcel_zone pz
         on pz.wml_id = amc.source_id
    LEFT JOIN resiaddress_ods_fct_account_services_days st 
         on st.wml_idx = amc.source_id  and st.parcel_zone_id = pz.zone_id
    LEFT JOIN resiaddress_ods_fct_aev3_st_serviced_cust_agg rt
    on rt.wml_id = amc.source_id and pz.zone_id = rt.zone_id
    WHERE rt.wml_id is NULL
    /*
    -- changed join to use dim_addr_key from wml_id to fix addresses having same_dim_addr_key and different wml_id issue.
    on rt.wml_id = amc.source_id
    where rt.wml_id is null
    */
    group by 
    amc.STANDARD_ADDRESS,
	amc.ADDRESS_NUMBER,
	amc.STREET_NAME_PRE_DIRECTIONAL,
	amc.STREET_NAME,
	amc.STREET_NAME_POST_TYPE,
	amc.OCCUPANCY_TYPE,
	amc.OCCUPANCY_IDENTIFIER,
	amc.PLACE_NAME,
	amc.STATE_NAME,
	amc.ZIP_CODE,
	LONGITUDE,
	LATITUDE,
	pz.zone_id,
    st.LOB,
	amc.SUMMARY,
	amc.RESIDENTIAL_DELIVERY_CD,
	amc.DELIVERY_POINT_VALIDATION_CD,
	amc.USPS_ACTIVE,
	amc.source_id,
	st.PRICE_GROUPING,
	st.LAST_MAS_NO::STRING,
	st.AGRMT_STATUS_CD,
	st.DIM_PRICING_CUST_CLASS_KEY,
	st.SERVICE_DAYS,
	pz.ZONE_LAYER_NAME,
	st.date_cancelled,
    st.date_started,
    st.ROUTED_IND,
    st.PARCEL_BUSINESS,
    amc.DIM_ADDRESS_KEY,
    amc.DIM_BASE_ADDR_KEY,
    st.LOB_NM
) x where ifnull(ADDRESS_NUMBER,'') <> ''
-- changed join to use dim_addr_key from wml_id to fix addresses having same_dim_addr_key and different wml_id issue.
QUALIFY DENSE_RANK() OVER(PARTITION BY DIM_ADDRESS_KEY,ZONE_ID,LAST_MAS_NO ORDER BY PDA_TYPE_DESC) = 1



