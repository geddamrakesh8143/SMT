-- Final agg table for PDA process
{{
    config(
        materialized='table'
    )
}}

with resiaddress_ods_fct_aev1_all_cust_agg as (

    select * from {{ ref('fct_aev1_all_cust_agg_postprocess') }}
 
),

RESIADDRESS_ODS_fct_aev3_st_all_cust_agg as (

    select * from {{ ref('fct_aev3_st_all_cust_agg_postprocess') }}
), 

resiaddress_ods_address_master_cleansed as (

    select * from {{ source('resiaddress_ods', 'address_master_cleansed') }}
  
),

resicontract_ods_pda_corelogic as (

    select * from {{ ref('ODS_PDA_CORELOGIC') }}
  
),

resiaddress_ods_dim_smart_truck_zones as (

    select * from {{ ref('dim_smart_truck_zones') }}
),

resicontract_ods_geo_zone  as (

    select * from {{ source('resicontract_ods', 'geo_zone') }}
),

resiaddress_ods_address_master_raw as (

    select * from {{ source('resiaddress_ods', 'address_master_raw') }}
),

resiaddress_ods_dim_cust_cancelled_account_agg_x as (

    select * from {{ ref('dim_cust_cancelled_account_agg_x') }}
), 

resiaddress_ods_dim_cust_account_agg_no_zone as 
(
    select * from {{ ref('dim_cust_account_agg_nozone') }}
)
 
 SELECT 
        ADDRESS::STRING AS ADDRESS,
        ADDRESS_NUMBER::STRING AS ADDRESS_NUMBER,
        STREET_NAME_PRE_DIRECTIONAL::STRING AS STREET_NAME_PRE_DIRECTIONAL,
        STREET_NAME::STRING AS STREET_NAME,
        STREET_NAME_POST_TYPE::STRING AS STREET_NAME_POST_TYPE,
        OCCUPANCY_TYPE::STRING AS OCCUPANCY_TYPE,
        OCCUPANCY_IDENTIFIER::STRING AS OCCUPANCY_IDENTIFIER,
        CITY::STRING AS CITY,
        STATE_NAME::STRING AS STATE_NAME,
        ZIP_CODE::STRING AS ZIP_CODE,
        SERVICE_LON::STRING AS SERVICE_LON,
        SERVICE_LAT::STRING AS SERVICE_LAT,
        ZONE_ID::STRING AS ZONE_ID, 
        LOB::STRING AS LOB,
        SUMMARY::STRING AS SUMMARY,
        RESIDENTIAL_DELIVERY_CD::STRING AS RESIDENTIAL_DELIVERY_CD,
        DELIVERY_POINT_VALIDATION_CD::STRING AS DELIVERY_POINT_VALIDATION_CD,
        USPS_ACTIVE::STRING AS USPS_ACTIVE,
        WML_ID::STRING AS WML_ID,
        PRICE_GROUPING::STRING AS PRICE_GROUPING,
        CUSTOMER_UNIQUE_NO::STRING AS CUSTOMER_UNIQUE_NO,
        AGRMT_STATUS_CD::STRING AS AGRMT_STATUS_CD,
        DIM_PRICING_CUST_CLASS_KEY::STRING AS DIM_PRICING_CUST_CLASS_KEY,
        SERVICE_DAYS::STRING AS SERVICE_DAYS,
        ZONE_LAYER_NAME::STRING AS ZONE_LAYER_NAME,
        --PDA_TYPE_DESC::STRING AS PDA_TYPE_DESC,
        --Changing PDA type desc for commercial records to Active irrespect of PDA RULES --08/20/2024 as per grant
        CASE WHEN PDA_TYPE_DESC = 'Suspect' and IFNULL(ROUTED_IND,'FALSE') = 'TRUE' and LOB_NM IN ('COMMERCIAL','INDUSTRIAL') THEN 'Active Serviced Routed'
             WHEN PDA_TYPE_DESC = 'Suspect' and  IFNULL(ROUTED_IND,'FALSE') = 'FALSE' and LOB_NM IN ('COMMERCIAL','INDUSTRIAL') THEN 'Active Serviced not Routed'
             WHEN PDA_TYPE_DESC = 'Suspect Not Serviced' and  IFNULL(ROUTED_IND,'FALSE') = 'FALSE' and LOB_NM IN ('COMMERCIAL','INDUSTRIAL') THEN 'Active Not Serviced Not Routed'
             WHEN PDA_TYPE_DESC = 'Suspect Not Serviced' and  IFNULL(ROUTED_IND,'FALSE') = 'TRUE' and LOB_NM IN ('COMMERCIAL','INDUSTRIAL') THEN 'Active Not Serviced Routed'
        ELSE PDA_TYPE_DESC END AS PDA_TYPE_DESC,
        Engine_Processed::STRING AS Engine_Processed,
        ROUTE_EXECUTION_DATE::STRING AS ROUTE_EXECUTION_DATE,
        ROUTE_TYPE::STRING AS ROUTE_TYPE,
        media_url::STRING AS media_url,
        arm_lift_datetime::STRING AS arm_lift_datetime,
        OCS_ROUTE_MATERIAL::STRING AS OCS_ROUTE_MATERIAL,
        Account_Cancel_date::STRING AS Account_Cancel_date,
        Account_Create_date::STRING AS Account_Create_date,
        PARCEL_BUSINESS::STRING AS PARCEL_BUSINESS,
        DIM_ADDRESS_KEY::STRING AS DIM_ADDRESS_KEY,
        DIM_BASE_ADDR_KEY::STRING AS DIM_BASE_ADDR_KEY,
        source::STRING AS source,
        CITYBILL_DELTA_IND::STRING AS CITYBILL_DELTA_IND,
        HASH_KEY,
        LOB_NM::STRING AS LOB_NM,
        CURRENT_TIMESTAMP() AS CREATE_DTM,
        CURRENT_TIMESTAMP() AS UPDATE_DTM
FROM (
 SELECT DISTINCT       
      IFNULL(amc.ADDRESS::string,'') AS ADDRESS,
	  IFNULL(amc.ADDRESS_NUMBER::string,'') AS ADDRESS_NUMBER,
	  IFNULL(amc.STREET_NAME_PRE_DIRECTIONAL::string,'') AS STREET_NAME_PRE_DIRECTIONAL ,
	  IFNULL(amc.STREET_NAME::string,'') AS STREET_NAME,
	  IFNULL(amc.STREET_NAME_POST_TYPE::string,'') AS STREET_NAME_POST_TYPE,
	  IFNULL(amc.OCCUPANCY_TYPE::string,'') AS OCCUPANCY_TYPE,
	  IFNULL(amc.OCCUPANCY_IDENTIFIER::string,'') AS OCCUPANCY_IDENTIFIER,
	  IFNULL(amc.CITY::string,'') AS CITY,
	  IFNULL(amc.STATE_NAME::string,'') AS STATE_NAME,
	  IFNULL(amc.ZIP_CODE::string,'') AS ZIP_CODE,
	  IFNULL(amc.SERVICE_LON::string,'') AS SERVICE_LON,
	  IFNULL(amc.SERVICE_LAT::string,'') AS SERVICE_LAT,
	  IFNULL(amc.ZONE_ID::string,'')  AS ZONE_ID,
	  IFNULL(amc.LOB::string,'') AS LOB,
	  IFNULL(amc.SUMMARY::string,'') AS SUMMARY,
	  IFNULL(amc.RESIDENTIAL_DELIVERY_CD::string,'') AS RESIDENTIAL_DELIVERY_CD,
	  IFNULL(amc.DELIVERY_POINT_VALIDATION_CD::string,'') AS DELIVERY_POINT_VALIDATION_CD,
	  IFNULL(amc.USPS_ACTIVE::string,'') AS USPS_ACTIVE,
      IFNULL(amc.WML_ID::string,'') AS WML_ID,
      IFNULL(amc.PRICE_GROUPING::string,'') AS PRICE_GROUPING,
      IFNULL(amc.LAST_MAS_NO::string,'0') AS CUSTOMER_UNIQUE_NO,
      IFNULL(amc.AGRMT_STATUS_CD::string,'') AS AGRMT_STATUS_CD,
      IFNULL(amc.DIM_PRICING_CUST_CLASS_KEY::string,'') AS DIM_PRICING_CUST_CLASS_KEY,
      IFNULL(amc.SERVICE_DAYS::string,'') AS SERVICE_DAYS,
      IFNULL(amc.ZONE_LAYER_NAME::string,'') AS ZONE_LAYER_NAME,
      --amc.PDA_TYPE_DESC,
      /*per grant request for CITY_BILL 09/06/2023*/
      CASE WHEN amc.CITYBILL_DELTA_IND = 'true' AND IFNULL(ROUTED_IND,'FALSE')  = 'FALSE' AND  amc.PDA_TYPE_DESC = 'Suspect' THEN 'Active Serviced not Routed'
           WHEN amc.CITYBILL_DELTA_IND = 'true' AND IFNULL(ROUTED_IND,'FALSE')  = 'TRUE' AND  amc.PDA_TYPE_DESC = 'Suspect' THEN 'Active Serviced Routed'
           WHEN amc.CITYBILL_DELTA_IND = 'true' AND IFNULL(ROUTED_IND,'FALSE')  = 'FALSE' AND  amc.PDA_TYPE_DESC = 'Suspect Not Serviced' THEN 'Active Not Serviced not Routed'
           WHEN amc.CITYBILL_DELTA_IND = 'true' AND IFNULL(ROUTED_IND,'FALSE')  = 'TRUE' AND  amc.PDA_TYPE_DESC = 'Suspect Not Serviced' THEN 'Active Not Serviced Routed'
      ELSE amc.PDA_TYPE_DESC END as PDA_TYPE_DESC,
      IFNULL(Engine_Processed::string,'') AS Engine_Processed,
      IFNULL(amc.ROUTE_EXECUTION_DATE::string,'') AS ROUTE_EXECUTION_DATE,
	  IFNULL(amc.ROUTE_TYPE::string,'') AS ROUTE_TYPE,
	  IFNULL(amc.media_url::string,'') AS media_url,
	  IFNULL(amc.arm_lift_datetime::string,'') AS arm_lift_datetime,
	  IFNULL(amc.OCS_ROUTE_MATERIAL::string,'') AS OCS_ROUTE_MATERIAL,
      IFNULL(amc.Account_Cancel_date::string,'') AS Account_Cancel_date, 
      IFNULL(amc.Account_Create_date::string,'') AS Account_Create_date,
      IFNULL(amc.PARCEL_BUSINESS::string,'') AS PARCEL_BUSINESS,
      IFNULL(amc.DIM_ADDRESS_KEY::STRING,'') AS DIM_ADDRESS_KEY,
      IFNULL(amc.DIM_BASE_ADDR_KEY::STRING,'') AS DIM_BASE_ADDR_KEY,
      IFNULL(amc.source::string,'') AS source, 
      IFNULL(amc.citybill_delta_ind,'') AS CITYBILL_DELTA_IND,
      amc.HASH_KEY,
      IFNULL(amc.LOB_NM,'') AS LOB_NM,
      IFNULL(amc.ROUTED_IND,'') as ROUTED_IND
FROM 
    (
SELECT 
    a.ADDRESS,
	a.ADDRESS_NUMBER,
	a.STREET_NAME_PRE_DIRECTIONAL ,
	a.STREET_NAME ,
	a.STREET_NAME_POST_TYPE ,
	a.OCCUPANCY_TYPE ,
	a.OCCUPANCY_IDENTIFIER ,
	a.CITY,
	a.STATE_NAME,
	a.ZIP_CODE,
	amc.LON AS SERVICE_LON,
	amc.LAT AS SERVICE_LAT,
    a.ZONE_ID,
	a.LOB,
	a.SUMMARY,
	a.RESIDENTIAL_DELIVERY_CD,
	a.DELIVERY_POINT_VALIDATION_CD,
	a.USPS_ACTIVE,
    a.WML_ID,
    a.PRICE_GROUPING,
    a.LAST_MAS_NO,
    a.AGRMT_STATUS_CD,
    a.DIM_PRICING_CUST_CLASS_KEY,
    a.SERVICE_DAYS,
    a.ZONE_LAYER_NAME,
    a.PDA_TYPE_DESC,
    a.Engine_Processed,
    a.ROUTE_EXECUTION_DATE,
	a.ROUTE_TYPE,
	a.media_url,
	a.arm_lift_datetime,
	a.OCS_ROUTE_MATERIAL,
    a.Account_Cancel_date, 
    a.Account_Create_date,
    a.PARCEL_BUSINESS,
    a.DIM_ADDRESS_KEY,
    a.DIM_BASE_ADDR_KEY,
    amc.source,
    amc.citybill_delta_ind::STRING as citybill_delta_ind,
    a.HASH_KEY,
    a.LOB_NM,
    a.ROUTED_IND
    FROM 
    (
        SELECT * FROM
        (
        --add_logic (case statement to assign customer_number for cancelled accounts)
        SELECT x.ADDRESS,
            x.ADDRESS_NUMBER,
            x.STREET_NAME_PRE_DIRECTIONAL ,
            x.STREET_NAME ,
            x.STREET_NAME_POST_TYPE ,
            x.OCCUPANCY_TYPE ,
            x.OCCUPANCY_IDENTIFIER ,
            x.CITY,
            x.STATE_NAME,
            x.ZIP_CODE,
            x.SERVICE_LON,
            x.SERVICE_LAT,
            x.ZONE_ID,
            x.LOB,
            x.SUMMARY,
            x.RESIDENTIAL_DELIVERY_CD,
            x.DELIVERY_POINT_VALIDATION_CD,
            x.USPS_ACTIVE,
            x.WML_ID,
            x.PRICE_GROUPING,
            CASE WHEN x.PDA_TYPE_DESC like '%Suspect%' and x.LAST_MAS_NO = '0' and IFNULL(xz.LAST_MAS_NO,'0') <> '0' THEN  TO_NUMBER(IFNULL(xz.LAST_MAS_NO,0)) ELSE TO_NUMBER(IFNULL(x.LAST_MAS_NO,0)) END as LAST_MAS_NO,
            CASE WHEN x.PDA_TYPE_DESC like '%Suspect%' and x.LAST_MAS_NO = '0' and IFNULL(xz.LAST_MAS_NO,'0') <> '0' THEN  xz.AGRMT_STATUS_CD ELSE x.AGRMT_STATUS_CD END as AGRMT_STATUS_CD,
            CASE WHEN x.PDA_TYPE_DESC like '%Suspect%' and x.LAST_MAS_NO = '0' and IFNULL(xz.LAST_MAS_NO,'0') <> '0' THEN  xz.DIM_PRICING_CUST_CLASS_KEY ELSE x.DIM_PRICING_CUST_CLASS_KEY END as DIM_PRICING_CUST_CLASS_KEY,
            x.SERVICE_DAYS,
            x.ZONE_LAYER_NAME,
            x.PDA_TYPE_DESC,
            x.Engine_Processed,
            x.ROUTE_EXECUTION_DATE,
            x.ROUTE_TYPE,
            x.media_url,
            x.arm_lift_datetime,
            x.OCS_ROUTE_MATERIAL,
            CASE WHEN x.PDA_TYPE_DESC like '%Suspect%' and x.LAST_MAS_NO = '0' and IFNULL(xz.LAST_MAS_NO,'0') <> '0' THEN  xz.DATE_CANCELLED::STRING ELSE x.Account_Cancel_date::STRING END as Account_Cancel_date,
            CASE WHEN x.PDA_TYPE_DESC like '%Suspect%' and x.LAST_MAS_NO = '0' and IFNULL(xz.LAST_MAS_NO,'0') <> '0' THEN  xz.DATE_STARTED::STRING ELSE x.Account_Create_date::STRING END as Account_Create_date,
            x.PARCEL_BUSINESS,
            x.DIM_ADDRESS_KEY,
            x.DIM_BASE_ADDR_KEY,
            x.HASH_KEY,
            CASE WHEN x.PDA_TYPE_DESC like '%Suspect%' and x.LAST_MAS_NO = '0' and IFNULL(xz.LAST_MAS_NO,'0') <> '0' THEN xz.LOB_NM ELSE x.LOB_NM END as LOB_NM,
            UPPER(COALESCE(x.ROUTED_IND,xz.ROUTED_IND)) as ROUTED_IND
        FROM
        --logic to add customers to existing users where zone is not matching -- added as part of stephan change
        (
        SELECT 
            a.ADDRESS,
            a.ADDRESS_NUMBER,
            a.STREET_NAME_PRE_DIRECTIONAL ,
            a.STREET_NAME ,
            a.STREET_NAME_POST_TYPE ,
            a.OCCUPANCY_TYPE ,
            a.OCCUPANCY_IDENTIFIER ,
            a.CITY,
            a.STATE_NAME,
            a.ZIP_CODE,
            a.SERVICE_LON,
            a.SERVICE_LAT,
            a.ZONE_ID,
            a.LOB,
            a.SUMMARY,
            a.RESIDENTIAL_DELIVERY_CD,
            a.DELIVERY_POINT_VALIDATION_CD,
            a.USPS_ACTIVE,
            a.WML_ID,
            a.PRICE_GROUPING,
            case when a.pda_type_desc ilike '%Suspect%' and a.LAST_MAS_NO = '0' and IFNULL(nz.LAST_MAS_NO,'0') <> '0' then  TO_NUMBER(IFNULL(nz.LAST_MAS_NO,0)) ELSE TO_NUMBER(IFNULL(a.LAST_MAS_NO,0)) END as LAST_MAS_NO,
            CASE WHEN a.PDA_TYPE_DESC ilike '%Suspect%' and a.LAST_MAS_NO = '0' and IFNULL(nz.LAST_MAS_NO,'0') <> '0' THEN  nz.AGRMT_STATUS_CD ELSE a.AGRMT_STATUS_CD END as AGRMT_STATUS_CD,
            CASE WHEN a.PDA_TYPE_DESC ilike '%Suspect%' and a.LAST_MAS_NO = '0' and IFNULL(nz.LAST_MAS_NO,'0') <> '0' THEN  nz.DIM_PRICING_CUST_CLASS_KEY ELSE a.DIM_PRICING_CUST_CLASS_KEY END as DIM_PRICING_CUST_CLASS_KEY,
            a.SERVICE_DAYS,
            a.ZONE_LAYER_NAME,
            a.PDA_TYPE_DESC,
            a.Engine_Processed,
            a.ROUTE_EXECUTION_DATE,
            a.ROUTE_TYPE,
            a.media_url,
            a.arm_lift_datetime,
            a.OCS_ROUTE_MATERIAL,
            CASE WHEN a.PDA_TYPE_DESC like '%Suspect%' and a.LAST_MAS_NO = '0' and IFNULL(nz.LAST_MAS_NO,'0') <> '0' THEN  nz.DATE_CANCELLED::STRING ELSE a.Account_Cancel_date::STRING END as Account_Cancel_date,
            CASE WHEN a.PDA_TYPE_DESC like '%Suspect%' and a.LAST_MAS_NO = '0' and IFNULL(nz.LAST_MAS_NO,'0') <> '0' THEN  nz.DATE_STARTED::STRING ELSE a.Account_Create_date::STRING END as Account_Create_date,
            a.PARCEL_BUSINESS,
            a.DIM_ADDRESS_KEY,
            a.DIM_BASE_ADDR_KEY,
            a.HASH_KEY,
            CASE WHEN a.PDA_TYPE_DESC like '%Suspect%' and a.LAST_MAS_NO = '0' and IFNULL(nz.LAST_MAS_NO,'0') <> '0' THEN nz.LOB_NM ELSE a.LOB_NM END as LOB_NM,
            UPPER(nz.ROUTED_IND::STRING) AS ROUTED_IND
        FROM 
        (
        SELECT 
            a.ADDRESS,
            a.ADDRESS_NUMBER,
            a.STREET_NAME_PRE_DIRECTIONAL ,
            a.STREET_NAME ,
            a.STREET_NAME_POST_TYPE ,
            a.OCCUPANCY_TYPE ,
            a.OCCUPANCY_IDENTIFIER ,
            a.CITY,
            a.STATE_NAME,
            a.ZIP_CODE,
            a.SERVICE_LON,
            a.SERVICE_LAT,
            a.ZONE_ID,
            a.LOB,
            a.SUMMARY,
            a.RESIDENTIAL_DELIVERY_CD,
            a.DELIVERY_POINT_VALIDATION_CD,
            a.USPS_ACTIVE,
            a.WML_ID,
            a.PRICE_GROUPING,
            a.LAST_MAS_NO,
            a.AGRMT_STATUS_CD,
            a.DIM_PRICING_CUST_CLASS_KEY,
            a.SERVICE_DAYS,
            a.ZONE_LAYER_NAME,
            a.PDA_TYPE_DESC,
            'AEV1' AS Engine_Processed,
            a.ROUTE_EXECUTION_DATE,
            a.ROUTE_TYPE,
            a.media_url,
            a.arm_lift_datetime,
            a.OCS_ROUTE_MATERIAL,
            a.Account_Cancel_date, 
            a.Account_Create_date,
            a.PARCEL_BUSINESS,
            a.DIM_ADDRESS_KEY,
            a.DIM_BASE_ADDR_KEY,
            a.HASH_KEY,
            a.LOB_NM
        FROM RESIADDRESS_ODS_fct_aev1_all_cust_agg a
        -- to exclude exclude AEV2 smarttruck zones
        WHERE a.ZONE_ID NOT IN (select distinct zone_id from resiaddress_ods_dim_smart_truck_zones where SMART_TUCK_ZONE = 'TRUE' ) 
        UNION ALL
        SELECT 
            a.ADDRESS,
            a.ADDRESS_NUMBER,
            a.STREET_NAME_PRE_DIRECTIONAL ,
            a.STREET_NAME ,
            a.STREET_NAME_POST_TYPE ,
            a.OCCUPANCY_TYPE ,
            a.OCCUPANCY_IDENTIFIER ,
            a.CITY,
            a.STATE_NAME,
            a.ZIP_CODE,
            a.SERVICE_LON,
            a.SERVICE_LAT,
            a.ZONE_ID,
            a.LOB,
            a.SUMMARY,
            a.RESIDENTIAL_DELIVERY_CD,
            a.DELIVERY_POINT_VALIDATION_CD,
            a.USPS_ACTIVE,
            a.WML_ID,
            a.PRICE_GROUPING,
            a.LAST_MAS_NO,
            a.AGRMT_STATUS_CD,
            a.DIM_PRICING_CUST_CLASS_KEY,
            a.SERVICE_DAYS,
            a.ZONE_LAYER_NAME,
            a.PDA_TYPE_DESC,
            'SSOT' AS Engine_Processed,
            a.ROUTE_EXECUTION_DATE,
            a.ROUTE_TYPE,
            a.media_url,
            a.arm_lift_datetime,
            a.OCS_ROUTE_MATERIAL,
            a.Account_Cancel_date, 
            a.Account_Create_date,
            a.PARCEL_BUSINESS,
            a.DIM_ADDRESS_KEY, 
            a.DIM_BASE_ADDR_KEY,
            a.HASH_KEY,
            a.LOB_NM
        FROM RESIADDRESS_ODS_fct_aev3_st_all_cust_agg a
        JOIN resiaddress_ods_dim_smart_truck_zones stz on stz.ZONE_ID = a.ZONE_ID
                where  stz.SMART_TUCK_ZONE = 'TRUE' 
        ) a 
        LEFT JOIN resiaddress_ods_dim_cust_account_agg_no_zone nz 
        on nz.wml_id = a.wml_id 
        )x 
        --add new logic (logic to assign customer_numbers to suspect accounts which are cancelled)
        LEFT JOIN resiaddress_ods_dim_cust_cancelled_account_agg_x xz 
        ON xz.wml_id = x.wml_id 
        )y 
    )  a
LEFT JOIN (select distinct a.source_id,a.source,b.LAT,b.LON,a.citybill_delta_ind from resiaddress_ods_address_master_cleansed  a
            join resiaddress_ods_address_master_raw b on a.source_id = b.source_id
            QUALIFY ROW_NUMBER() OVER(PARTITION BY a.source_id order by a.source_id) = 1
            ) amc
ON amc.source_id = a.wml_id
    ) amc
) xy WHERE IFNULL(ADDRESS_NUMBER,'') <> ''