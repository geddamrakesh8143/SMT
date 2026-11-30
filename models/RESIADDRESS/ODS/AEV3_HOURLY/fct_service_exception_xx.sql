--unique_key=['UNIQUE_ID']  , merge_exclude_columns=['EXCEPTION_ID'] --merge_exclude_columns = ['EXCEPTION_ID']
{{
    config(
        materialized='table'        
    )
}}

WITH RESIADDRESS_ODS_NOT_OUTS AS
(
    SELECT * FROM  {{ ref('not_outs') }}
),

RESIADDRESS_ODS_FCT_CUSTOMER_IDENTIFICATION AS
(
    SELECT * FROM {{ ref('fct_customer_identification') }}
),

RESIADDRESS_ODS_FCT_PLAN_SERVICE AS 
(
    SELECT * FROM {{ source('resiaddress_ods', 'fct_plan_service') }}
),

RESIADDRESS_ODS_FCT_SERVICE_EXCEPTION AS 
(
    SELECT * FROM {{ source('resiaddress_ods', 'fct_service_exception') }}
)

SELECT 
       EXCEPTION_ID::NUMBER(38,0) + Rnk ::NUMBER(38,0)               AS EXCEPTION_ID
      ,PLAN_ID::NUMBER(38,0)                     AS PLAN_ID
      ,CUST_UNIQ_ID::VARCHAR(255)                AS CUST_UNIQ_ID 
      ,ORDER_DATE::VARCHAR(255)                  AS ORDER_DATE
      ,Trnsxn_ID::VARCHAR(255)                   AS Trnsxn_ID 
      ,Trnsxn_DATE::VARCHAR(255)                 AS Trnsxn_DATE
      ,MEDIA_URL                                 AS MEDIA_URL
      ,DRIVER_NAME::VARCHAR(255)                 AS DRIVER_NAME
      ,DRIVER_COMMENT                            AS DRIVER_COMMENT
      ,CNTNR_STATUS::VARCHAR(255)                AS CNTNR_STATUS
      ,EXCPT_CODE::VARCHAR(255)                  AS EXCPT_CODE
      ,SRV_UNIQ_ID::INT                          AS SRV_UNIQ_ID
      ,NUM_OF_CNTNR::INT                         AS NUM_OF_CNTNR
      ,CUST_ORDER_NUM::VARCHAR(255)              AS CUST_ORDER_NUM
      ,ROUTE_NUM::VARCHAR(255)                   AS ROUTE_NUM
      ,CUSTOMER_NUMBER::NUMBER(7,0)              AS CUSTOMER_NUMBER
	  ,PARCEL_CENTROID_LAT::FLOAT                AS PARCEL_CENTROID_LAT
	   ,PARCEL_CENTROID_LON::FLOAT               AS PARCEL_CENTROID_LON
	   ,ROUTE_ORDER_KEY::NUMBER(38,0)            AS  ROUTE_ORDER_KEY 
	   ,COLLECT_INFO::VARCHAR(55)                AS COLLECT_INFO
	   ,SERVICE_CODE::VARCHAR(10)                AS SERVICE_CODE
      ,HAULING_SITE::VARCHAR(12)                 AS HAULING_SITE
	   ,DIM_COLLECT_LOB_KEY::VARCHAR(10)         AS DIM_COLLECT_LOB_KEY
	   ,DIM_COLLECT_SUB_LOB_KEY::VARCHAR(20)     AS DIM_COLLECT_SUB_LOB_KEY
	   ,SERVICE_TIME::VARCHAR(50)                AS SERVICE_TIME
	   ,VEHICLE_NO::VARCHAR(6)                   AS VEHICLE_NO
	   ,WML_ID::VARCHAR(256)                     AS WML_ID
	   ,UNIQUE_ID 
	   ,JSON_STRING
      ,WASTE_TYPE_DESC::VARCHAR(255)            AS WASTE_TYPE_DESC
      ,CURRENT_TIMESTAMP()                      AS AUDIT_DTM
      ,CURRENT_TIMESTAMP()                      AS UPDATE_DTM
FROM
(

SELECT DISTINCT 
       dx.EXCEPTION_ID 
      ,ROW_NUMBER() OVER(ORDER BY c.PLAN_ID) as Rnk
      ,c.PLAN_ID::NUMBER(38,0)                      AS PLAN_ID
      ,ax.CUSTOMER_UNIQUE_NO::VARCHAR(255)          AS CUST_UNIQ_ID 
      ,ax.ROUTE_EXECUTION_DATE::VARCHAR(255)        AS ORDER_DATE
      ,ax.UNIQUE_ID::VARCHAR(255)                   AS Trnsxn_ID 
      ,ax.ROUTE_EXECUTION_DATE::VARCHAR(255)        AS Trnsxn_DATE
      ,''                                           AS MEDIA_URL
      ,''::VARCHAR(255)                             AS DRIVER_NAME
      ,''                                           AS DRIVER_COMMENT
      ,'Confirmed Positive'::VARCHAR(255)           AS CNTNR_STATUS
      ,'Not Out / Container Empty'::VARCHAR(255)    AS EXCPT_CODE
      ,ax.SERVICE_UNIQUE_ID::INT                    AS SRV_UNIQ_ID
      ,IFNULL(c.Container_Count,1)::INT             AS NUM_OF_CNTNR
      ,ax.ROUTE_KEY::VARCHAR(255)                   AS CUST_ORDER_NUM
      ,ax.ROUTE_NUM::VARCHAR(255)                   AS ROUTE_NUM
      ,ax.CUSTOMER_NUMBER::NUMBER(7,0)              AS CUSTOMER_NUMBER
	   ,ax.PARCEL_CENTROID_LAT::FLOAT               AS PARCEL_CENTROID_LAT
	   ,ax.PARCEL_CENTROID_LON::FLOAT               AS PARCEL_CENTROID_LON
	   ,ax.ROUTE_KEY::NUMBER(38,0)                  AS  ROUTE_ORDER_KEY 
	   ,ax.COLLECT_INFO::VARCHAR(55)                AS COLLECT_INFO
	   ,ax.SERVICE_CODE::VARCHAR(10)                AS SERVICE_CODE
       ,ax.HAULING_SITE::VARCHAR(12)                 AS HAULING_SITE
	   ,ax.DIM_COLLECT_LOB_KEY::VARCHAR(10)         AS DIM_COLLECT_LOB_KEY
	   ,ax.DIM_COLLECT_SUB_LOB_KEY::VARCHAR(20)     AS DIM_COLLECT_SUB_LOB_KEY
	   ,ax.SERVICE_TIME::VARCHAR(50)                AS SERVICE_TIME
	   ,ax.VEHICLE_NO::VARCHAR(6)                   AS VEHICLE_NO
	   ,ax.WML_ID::VARCHAR(256)                     AS WML_ID
	   ,ax.UNIQUE_ID 
	   ,ax.JSON_STRING
      ,ax.MATERIAL_CATEGORY::VARCHAR(255)           AS WASTE_TYPE_DESC
FROM 
(
SELECT a.*,b.MATERIAL_CATEGORY,b.ROUTE_KEY FROM RESIADDRESS_ODS_NOT_OUTS a
JOIN 
    (
        SELECT DISTINCT ROUTE_ID, SITE_CD, VEHICLE_NO, MATERIAL_CATEGORY, ROUTE_DATE,ROUTE_KEY 
            FROM RESIADDRESS_ODS_FCT_CUSTOMER_IDENTIFICATION WHERE ROUTE_DATE >= CURRENT_DATE() - 1
    ) b
ON a.ROUTE_NUM = b.ROUTE_ID
AND a.HAULING_SITE = b.SITE_CD
AND a.VEHICLE_NO::VARCHAR(30)  = b.VEHICLE_NO::VARCHAR(30) 
AND a.ROUTE_EXECUTION_DATE = b.ROUTE_DATE
AND b.ROUTE_KEY::VARCHAR(30)  = a.ROUTE_ORDER_KEY::VARCHAR(30) 
WHERE a.ROUTE_EXECUTION_DATE >= CURRENT_DATE()-1
) ax
JOIN RESIADDRESS_ODS_FCT_PLAN_SERVICE c
ON ax.CUSTOMER_UNIQUE_NO = c.CUST_UNIQ_ID
AND ax.ROUTE_EXECUTION_DATE = c.PLAN_DATE
AND ax.MATERIAL_CATEGORY = c.WASTE_TYPE_DESC
LEFT OUTER JOIN RESIADDRESS_ODS_FCT_SERVICE_EXCEPTION b
     ON ax.UNIQUE_ID = b.UNIQUE_ID
LEFT OUTER JOIN (SELECT IFNULL(MAX(EXCEPTION_ID),1000000001) as EXCEPTION_ID FROM RESIADDRESS_ODS_FCT_SERVICE_EXCEPTION) dx on 1=1
WHERE b.UNIQUE_ID IS NULL 
)
