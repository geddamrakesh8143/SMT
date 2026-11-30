{{
    config(
        materialized='table'
    )
}}

with resiaddress_ods_fct_ae_v3_comp_3rdeye as (

    select * from  {{ ref('fct_aev3_comp_3rdeye') }}
  
),

resiaddress_ods_fct_account_services_days as (

    select * from {{ ref('fct_account_services_days') }} 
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
       CASE WHEN DIM_PRICING_CUST_CLASS_KEY <> case when ZONE_LAYER_NAME IN ('PRICING_OMR','SOS_OMR','SOS_OTHER','OPEN MARKET','HOA') THEN 'OPEN MARKET' 
                                                                                     ELSE IFNULL(ZONE_LAYER_NAME,'') END THEN 'Suspect' ELSE PDA_TYPE_DESC END AS PDA_TYPE_DESC,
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
SELECT  DISTINCT 
    IFNULL(pda_st.ADDRESS,'') AS ADDRESS,
	IFNULL(pda_st.ADDRESS_NUMBER,'') AS ADDRESS_NUMBER,
	IFNULL(pda_st.STREET_NAME_PRE_DIRECTIONAL ,'') AS STREET_NAME_PRE_DIRECTIONAL,
	IFNULL(pda_st.STREET_NAME ,'') AS STREET_NAME,
	IFNULL(pda_st.STREET_NAME_POST_TYPE ,'') AS STREET_NAME_POST_TYPE,
	IFNULL(pda_st.OCCUPANCY_TYPE ,'') AS OCCUPANCY_TYPE,
	IFNULL(pda_st.OCCUPANCY_IDENTIFIER ,'') AS OCCUPANCY_IDENTIFIER,
	IFNULL(pda_st.CITY,'') AS CITY,
	IFNULL(pda_st.STATE_NAME,'') AS STATE_NAME,
	IFNULL(pda_st.ZIP_CODE,'') AS ZIP_CODE,
	pda_st.SERVICE_LON,
	pda_st.SERVICE_LAT,
	IFNULL(pda_st.ZONE_ID,'') AS ZONE_ID,
	pda_st.LOB,
	pda_st.SUMMARY,
	pda_st.RESIDENTIAL_DELIVERY_CD,
	pda_st.DELIVERY_POINT_VALIDATION_CD,
	pda_st.USPS_ACTIVE,
    pda_st.CONFIDENCE_FLG AS CONFIDENCE_FLAG,
    pda_st.WML_ID,
    IFNULL(st.PRICE_GROUPING,'') AS PRICE_GROUPING,
    IFNULL(st.LAST_MAS_NO::STRING,'0') AS LAST_MAS_NO,
    IFNULL(st.AGRMT_STATUS_CD,'') AS AGRMT_STATUS_CD,
    IFNULL(st.DIM_PRICING_CUST_CLASS_KEY,'') DIM_PRICING_CUST_CLASS_KEY,
    st.SERVICE_DAYS,
    pda_st.ZONE_LAYER_NAME,
CASE WHEN IFNULL(DIM_PRICING_CUST_CLASS_KEY,'') = case when pda_st.ZONE_LAYER_NAME IN ('PRICING_OMR','SOS_OMR','SOS_OTHER','OPEN MARKET','HOA') THEN 'OPEN MARKET' 
                                                                                     ELSE IFNULL(pda_st.ZONE_LAYER_NAME,'') END
        THEN 
            CASE WHEN IFNULL(st.DATE_CANCELLED,'1900-01-01') >= IFNULL(pda_st.LAST_SERVICED_DATE,current_date())
                  THEN 
                      CASE WHEN pda_st.ZONE_LAYER_NAME IN ('FRANCHISE')
                          THEN 
                                CASE  WHEN IFNULL(st.routed_ind,'FALSE') = 'TRUE' THEN 
                                                                                                    CASE WHEN MAX(st.PDA_TYPE_DESC) = 3 THEN 'Active Serviced Routed'
                                                                                                        WHEN MAX(st.PDA_TYPE_DESC) = 2 THEN 'Active Cutoff/Active Written off Serviced Routed'
                                                                                                        ELSE 'Suspect'
                                                                                                    END
                                        WHEN IFNULL(st.routed_ind,'FALSE') = 'FALSE' THEN 
                                                                                                    CASE WHEN MAX(st.PDA_TYPE_DESC) = 3 THEN 'Active Serviced not Routed'
                                                                                                        WHEN MAX(st.PDA_TYPE_DESC) = 2 THEN 'Active Cutoff/Active Written off Serviced not Routed'
                                                                                                        ELSE 'Suspect'
                                                                                                    END
                                END 
                      WHEN pda_st.ZONE_LAYER_NAME IN ('SOS_OMR','PRICING_OMR','SOS_OTHER','HOA','OPEN MARKET') 
                          THEN 
                                          CASE WHEN IFNULL(st.routed_ind,'FALSE')  = 'TRUE' THEN 
                                                                                              CASE WHEN pda_st.LOB ='14' AND st.LOB = '14' AND MAX(st.PDA_TYPE_DESC) = 3 THEN 'Active Serviced Routed'
                                                                                                  WHEN pda_st.LOB ='14' AND st.LOB = '14' AND MAX(st.PDA_TYPE_DESC) = 2 THEN 'Active Cutoff/Active Written off Serviced Routed'
                                                                                                  WHEN pda_st.LOB ='14' AND st.LOB = '14' AND MAX(st.PDA_TYPE_DESC) = 1 THEN 'Suspect'
                                                                                                  WHEN pda_st.LOB ='15' AND st.LOB = '15' AND MAX(st.PDA_TYPE_DESC) = 3 THEN 'Active Serviced Routed'
                                                                                                  WHEN pda_st.LOB ='15' AND st.LOB = '15' AND MAX(st.PDA_TYPE_DESC) = 2 THEN 'Active Cutoff/Active Written off Serviced Routed'
                                                                                                  WHEN pda_st.LOB ='15' AND st.LOB = '15' AND MAX(st.PDA_TYPE_DESC) = 1 THEN 'Suspect'
                                                                                                  WHEN pda_st.LOB ='16' AND st.LOB = '16' AND MAX(st.PDA_TYPE_DESC) = 3 THEN 'Active Serviced Routed'
                                                                                                  WHEN pda_st.LOB ='16' AND st.LOB = '16' AND MAX(st.PDA_TYPE_DESC) = 2 THEN 'Active Cutoff/Active Written off Serviced Routed'
                                                                                                  WHEN pda_st.LOB ='16' AND st.LOB = '16' AND MAX(st.PDA_TYPE_DESC) = 1 THEN 'Suspect'
                                                                                                  WHEN pda_st.LOB ='17' AND st.LOB = '17' AND MAX(st.PDA_TYPE_DESC) = 3 THEN 'Active Serviced Routed'
                                                                                                  WHEN pda_st.LOB ='17' AND st.LOB = '17' AND MAX(st.PDA_TYPE_DESC) = 2 THEN 'Active Cutoff/Active Written off Serviced Routed'
                                                                                                  WHEN pda_st.LOB ='17' AND st.LOB = '17' AND MAX(st.PDA_TYPE_DESC) = 1 THEN 'Suspect'
                                                                                                  WHEN IFNULL(pda_st.LOB,'20') IN ('14','15','17','16','20')  AND IFNULL(st.LOB,'20') ='20' AND MAX(st.PDA_TYPE_DESC) = 3 THEN 'Active Serviced Routed'
                                                                                                  WHEN IFNULL(pda_st.LOB,'20') IN ('14','15','17','16','20')  AND IFNULL(st.LOB,'20') ='20' AND MAX(st.PDA_TYPE_DESC) = 2 THEN 'Active Cutoff/Active Written off Serviced Routed'
                                                                                                  WHEN IFNULL(pda_st.LOB,'20') IN ('14','15','17','16','20')  AND IFNULL(st.LOB,'20') ='20' AND MAX(st.PDA_TYPE_DESC) = 1 THEN 'Suspect'
                                                                                                  WHEN IFNULL(pda_st.LOB,'20') ='20' AND IFNULL(st.LOB,'20') IN ('14','15','17','16','20')  AND MAX(st.PDA_TYPE_DESC) = 3 THEN 'Active Serviced Routed'
                                                                                                  WHEN IFNULL(pda_st.LOB,'20') ='20' AND IFNULL(st.LOB,'20') IN ('14','15','17','16','20')  AND MAX(st.PDA_TYPE_DESC) = 2 THEN 'Active Cutoff/Active Written off Serviced Routed'
                                                                                                  WHEN IFNULL(pda_st.LOB,'20') ='20' AND IFNULL(st.LOB,'20') IN ('14','15','17','16','20')  AND MAX(st.PDA_TYPE_DESC) = 1 THEN 'Suspect'
                                                                                              ELSE 
                                                                                                    CASE WHEN MAX(st.PDA_TYPE_DESC) = 3 THEN 'Active Serviced Routed'
                                                                                                         WHEN MAX(st.PDA_TYPE_DESC) = 2 THEN 'Active Cutoff/Active Written off Serviced Routed' 
                                                                                                         WHEN MAX(st.PDA_TYPE_DESC) = 1 THEN 'Suspect'
                                                                                                    ELSE 'Suspect' END
                                                                                              END
                                              WHEN IFNULL(st.routed_ind,'FALSE')  = 'FALSE' THEN 
                                                                                              CASE WHEN pda_st.LOB ='14' AND st.LOB = '14' AND MAX(st.PDA_TYPE_DESC) = 3 THEN 'Active Serviced not Routed'
                                                                                                  WHEN pda_st.LOB ='14' AND st.LOB = '14' AND MAX(st.PDA_TYPE_DESC) = 2 THEN 'Active Cutoff/Active Written off Serviced not Routed'
                                                                                                  WHEN pda_st.LOB ='14' AND st.LOB = '14' AND MAX(st.PDA_TYPE_DESC) = 1 THEN 'Suspect'
                                                                                                  WHEN pda_st.LOB ='15' AND st.LOB = '15' AND MAX(st.PDA_TYPE_DESC) = 3 THEN 'Active Serviced not Routed'
                                                                                                  WHEN pda_st.LOB ='15' AND st.LOB = '15' AND MAX(st.PDA_TYPE_DESC) = 2 THEN 'Active Cutoff/Active Written off Serviced not Routed'
                                                                                                  WHEN pda_st.LOB ='15' AND st.LOB = '15' AND MAX(st.PDA_TYPE_DESC) = 1 THEN 'Suspect'
                                                                                                  WHEN pda_st.LOB ='16' AND st.LOB = '16' AND MAX(st.PDA_TYPE_DESC) = 3 THEN 'Active Serviced not Routed'
                                                                                                  WHEN pda_st.LOB ='16' AND st.LOB = '16' AND MAX(st.PDA_TYPE_DESC) = 2 THEN 'Active Cutoff/Active Written off Serviced not Routed'
                                                                                                  WHEN pda_st.LOB ='16' AND st.LOB = '16' AND MAX(st.PDA_TYPE_DESC) = 1 THEN 'Suspect'
                                                                                                  WHEN pda_st.LOB ='17' AND st.LOB = '17' AND MAX(st.PDA_TYPE_DESC) = 3 THEN 'Active Serviced not Routed'
                                                                                                  WHEN pda_st.LOB ='17' AND st.LOB = '17' AND MAX(st.PDA_TYPE_DESC) = 2 THEN 'Active Cutoff/Active Written off Serviced not Routed'
                                                                                                  WHEN pda_st.LOB ='17' AND st.LOB = '17' AND MAX(st.PDA_TYPE_DESC) = 1 THEN 'Suspect'
                                                                                                  WHEN IFNULL(pda_st.LOB,'20') IN ('14','15','17','16','20')  AND IFNULL(st.LOB,'20') ='20' AND MAX(st.PDA_TYPE_DESC) = 3 THEN 'Active Serviced not Routed'
                                                                                                  WHEN IFNULL(pda_st.LOB,'20') IN ('14','15','17','16','20')  AND IFNULL(st.LOB,'20') ='20' AND MAX(st.PDA_TYPE_DESC) = 2 THEN 'Active Cutoff/Active Written off Serviced not Routed'
                                                                                                  WHEN IFNULL(pda_st.LOB,'20') IN ('14','15','17','16','20')  AND IFNULL(st.LOB,'20') ='20' AND MAX(st.PDA_TYPE_DESC) = 1 THEN 'Suspect'
                                                                                                  WHEN IFNULL(pda_st.LOB,'20') ='20' AND IFNULL(st.LOB,'') IN ('14','15','17','16','20')  AND MAX(st.PDA_TYPE_DESC) = 3 THEN 'Active Serviced not Routed'
                                                                                                  WHEN IFNULL(pda_st.LOB,'20') ='20' AND IFNULL(st.LOB,'') IN ('14','15','17','16','20')  AND MAX(st.PDA_TYPE_DESC) = 2 THEN 'Active Cutoff/Active Written off Serviced not Routed'
                                                                                                  WHEN IFNULL(pda_st.LOB,'20') ='20' AND IFNULL(st.LOB,'') IN ('14','15','17','16','20')  AND MAX(st.PDA_TYPE_DESC) = 1 THEN 'Suspect'
                                                                                              ELSE 
                                                                                                    CASE WHEN MAX(st.PDA_TYPE_DESC) = 3 THEN 'Active Serviced Routed'
                                                                                                         WHEN MAX(st.PDA_TYPE_DESC) = 2 THEN 'Active Cutoff/Active Written off Serviced Routed' 
                                                                                                         WHEN MAX(st.PDA_TYPE_DESC) = 1 THEN 'Suspect'
                                                                                                    ELSE 'Suspect' END
                                                                                              END
                                        ELSE 
                                            CASE 
                                                WHEN IFNULL(st.routed_ind,'FALSE') = 'TRUE'  AND MAX(st.PDA_TYPE_DESC) = 3 THEN 'Active Serviced Routed'
                                                WHEN IFNULL(st.routed_ind,'FALSE') = 'TRUE'  AND MAX(st.PDA_TYPE_DESC) = 2 THEN 'Active Cutoff/Active Written off Serviced Routed'
                                                WHEN IFNULL(st.routed_ind,'FALSE') = 'FALSE'  AND MAX(st.PDA_TYPE_DESC) = 3 THEN 'Active Serviced not Routed'
                                                WHEN IFNULL(st.routed_ind,'FALSE') = 'FALSE'  AND MAX(st.PDA_TYPE_DESC) = 2 THEN 'Active Cutoff/Active Written off Serviced not Routed'
                                            ELSE 'Suspect'  END 
                                        END
                      ELSE 
                            CASE 
                                 WHEN IFNULL(st.routed_ind,'FALSE') = 'TRUE'  AND MAX(st.PDA_TYPE_DESC) = 3 THEN 'Active Serviced Routed'
                                 WHEN IFNULL(st.routed_ind,'FALSE') = 'TRUE'  AND MAX(st.PDA_TYPE_DESC) = 2 THEN 'Active Cutoff/Active Written off Serviced Routed'
                                 WHEN IFNULL(st.routed_ind,'FALSE') = 'FALSE'  AND MAX(st.PDA_TYPE_DESC) = 3 THEN 'Active Serviced not Routed'
                                 WHEN IFNULL(st.routed_ind,'FALSE') = 'FALSE'  AND MAX(st.PDA_TYPE_DESC) = 2 THEN 'Active Cutoff/Active Written off Serviced not Routed'
                                 ELSE 'Suspect' END
                      END
            ELSE 'Suspect' END
ELSE 'Suspect' END  AS PDA_TYPE_DESC,
    '' AS ROUTE_EXECUTION_DATE,
	'' AS ROUTE_TYPE,
	'' AS media_url,
	'' AS arm_lift_datetime,
	'' AS OCS_ROUTE_MATERIAL,
    IFNULL(st.date_cancelled::STRING,'') AS Account_Cancel_date, 
    IFNULL(st.date_started::STRING,'') AS Account_Create_date,
	st.PARCEL_BUSINESS,
    pda_st.DIM_ADDRESS_KEY,
    pda_st.DIM_BASE_ADDR_KEY,
    st.LOB_NM
    --CASE WHEN pda_st.LOB IN ('14','15','16','17') THEN st.WASTE_TYPE_DESC ELSE '' END AS WASTE_TYPE_DESC
FROM
    (
        SELECT 
                        pda_st.STANDARD_ADDRESS AS ADDRESS,
                        pda_st.ADDRESS_NUMBER AS ADDRESS_NUMBER,
                        pda_st.STREET_NAME_PRE_DIRECTIONAL AS STREET_NAME_PRE_DIRECTIONAL,
                        pda_st.STREET_NAME AS STREET_NAME,
                        pda_st.STREET_NAME_POST_TYPE AS STREET_NAME_POST_TYPE,
                        pda_st.OCCUPANCY_TYPE AS OCCUPANCY_TYPE,
                        pda_st.OCCUPANCY_IDENTIFIER AS OCCUPANCY_IDENTIFIER,
                        pda_st.PLACE_NAME AS CITY,
                        pda_st.STATE_NAME AS STATE_NAME,
                        pda_st.ZIP_CODE AS ZIP_CODE,
                        pda_st.SERVICE_LON,
                        pda_st.SERVICE_LAT,
                        pda_st.zone_layer_name,
                        pda_st.ZONE_ID,
                        pda_st.LOB,
                        pda_st.SUMMARY,
                        pda_st.RESIDENTIAL_DELIVERY_CD,
                        pda_st.DELIVERY_POINT_VALIDATION_CD,
                        pda_st.USPS_ACTIVE,
                        pda_st.WML_ID AS WML_ID,
                        SERVICE_DATE AS LAST_SERVICED_DATE,
                        CONFIDENCE_FLG,
                        pda_st.DIM_ADDRESS_KEY,
                        pda_st.DIM_BASE_ADDR_KEY
                    FROM resiaddress_ods_fct_ae_v3_comp_3rdeye as pda_st  
                    Qualify ROW_NUMBER() over(partition by wml_id,lob,zone_id,zone_layer_name ORDER BY wml_id,service_date desc)=1
    ) pda_st
LEFT JOIN resiaddress_ods_fct_account_services_days st 
            on st.wml_idx = pda_st.wml_id AND CASE WHEN st.LOB IN ('14','15','16','17') AND  pda_st.LOB IN ('14','15','16','17') 
                                                        THEN st.LOB  = pda_st.LOB 
                                                    ELSE 1=1 END
GROUP BY 
pda_st.ADDRESS,
	pda_st.ADDRESS_NUMBER,
	pda_st.STREET_NAME_PRE_DIRECTIONAL ,
	pda_st.STREET_NAME ,
	pda_st.STREET_NAME_POST_TYPE ,
	pda_st.OCCUPANCY_TYPE ,
	pda_st.OCCUPANCY_IDENTIFIER ,
	pda_st.CITY,
	pda_st.STATE_NAME,
	pda_st.ZIP_CODE,
	pda_st.SERVICE_LON,
	pda_st.SERVICE_LAT,
	pda_st.ZONE_LAYER_NAME,
	pda_st.LOB,
	pda_st.SUMMARY,
	pda_st.RESIDENTIAL_DELIVERY_CD,
	pda_st.DELIVERY_POINT_VALIDATION_CD,
	pda_st.USPS_ACTIVE,
    pda_st.CONFIDENCE_FLG,
    pda_st.WML_ID,
    st.PRICE_GROUPING,
    st.LAST_MAS_NO,
    st.AGRMT_STATUS_CD,
    st.DIM_PRICING_CUST_CLASS_KEY,
    pda_st.ZONE_ID,
    st.SERVICE_DAYS,
    --st.ZONE_LAYER_NAME,
    st.LOB,
    st.DATE_CANCELLED,
    pda_st.LAST_SERVICED_DATE,
    st.routed_ind,
    st.DATE_STARTED,
	st.PARCEL_BUSINESS,
    pda_st.DIM_ADDRESS_KEY,
    pda_st.DIM_BASE_ADDR_KEY,
    st.LOB_NM
)
--added city to get all records for same wml_id
QUALIFY ROW_NUMBER() OVER(PARTITION BY wml_id,LAST_MAS_NO,ZONE_ID ORDER BY IFNULL(PDA_TYPE_DESC,'XX'))=1 -->extra check just to make sure no duplicates are flowing downstream