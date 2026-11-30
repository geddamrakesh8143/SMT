--single family
/*
--validation query
select a.*,c.VENDOR_MEDIA_PAGE from prd_resiaddress.ods.not_outs a
JOIN PRD_3RDEYE.ODS.NOT_OUT_MEDIA b
on a.unique_id = b.TRANSACTIONID
JOIN PRD_3RDEYE.ODS.NOT_OUT_EVENTS c
on b.eventid = c.eventid
where a.route_execution_date = '2024-01-27'
and c.EVENT_DATE = '2024-01-27'
and b.source_system = 'EADM'
and a.route_num = 'U6J5';
*/

{{
    config(
        materialized='incremental',
        unique_key=['UNIQUE_ID']  ,
        pre_hook= "
                    DELETE FROM {{ source('resiaddress_ods', 'not_outs_preprocess') }}
                    WHERE ROUTE_EXECUTION_DATE <> CURRENT_DATE()
                  "
    )
}}

WITH resiaddress_ods_fct_customer_identification as
(
    /*90 min wait time logic */
    select a.*,REPLACE(HASH(concat(a.wml_id,'-', to_varchar(a.CUSTOMER_UNIQUE_NO),'-',a.ROUTE_ID,'-',a.ROUTE_DATE)),'-','N')::string as unique_id
     from 
        (
        select * from {{ source('resiaddress_ods', 'fct_customer_identification') }}
            where event_id = '0' and PARCEL_CENTROID_LAT <> '0.00' and CREATEDTM <= dateadd(min,-90,CURRENT_TIMESTAMP()) and route_date = current_date()
        ) a
    LEFT JOIN 
        (
        select * from {{ source('resiaddress_ods', 'fct_customer_identification') }}
            where event_id <> '0' and route_date = current_date()
        ) b
    ON a.ROUTE_ID = b.ROUTE_ID
    AND a.SITE_CD = b.SITE_CD
    AND a.ROUTE_DATE = b.ROUTE_DATE
    AND a.VEHICLE_NO = b.VEHICLE_NO
    AND a.ROUTE_KEY = b.ROUTE_KEY
    AND a.CUSTOMER_UNIQUE_NO = b.CUSTOMER_UNIQUE_NO
    WHERE b.CUSTOMER_UNIQUE_NO IS NULL
),

resiaddress_ods_fct_customer_identification_x as
(
    select * from {{ source('resiaddress_ods', 'fct_customer_identification') }}
),

/*
resiaddress_ods_event_routes_vw as
(
    select * from {{ source('resiaddress_ods', 'event_routes_vw') }}
),
*/
resiaddress_ods_not_outs as
(
    select * from {{ source('resiaddress_ods', 'not_outs') }}
),

resiaddress_ods_fct_customer_grouping as
(
    select * from  {{ source('resiaddress_ods', 'fct_customer_grouping') }}
),

resiaddress_ods_aae_daily_processed_counts as 
(
    select * from {{ ref('aae_daily_processed_counts') }}
),

resiaddress_ods_dim_cust_account_agg as
(
    select * from  {{ source('resiaddress_ods', 'dim_cust_account_agg') }}
),

resiaddress_ods_fct_mas_customer_service_days as 
(
    select * from {{ ref('fct_mas_customer_service_days') }}
),

CTE AS
(
SELECT
    dx.CUSTOMER_UNIQUE_NO,
    dx.CUSTOMER_NUMBER,
    dx.PARCEL_CENTROID_LAT,
    dx.PARCEL_CENTROID_LON,
    dx.ROUTE_ORDER_KEY,
    dx.COLLECT_INFO,
    dx.SERVICE_CODE,
    dx.ROUTE_NUM,
    dx.SERVICE_UNIQUE_ID,
    dx.ROUTE_EXECUTION_DATE,
    dx.HAULING_SITE,
    dx.DIM_COLLECT_LOB_KEY,
    dx.DIM_COLLECT_SUB_LOB_KEY,
    dx.SERVICE_TIME,  
    dx.VEHICLE_NO,
    dx.WML_ID,
    dx.UNIQUE_ID,
    TO_JSON(dx.JSON_STRING) AS JSON_STRING,
	dx.material_category
FROM
(
SELECT 
DISTINCT cx.CUSTOMER_UNIQUE_NO
               ,cx.CUSTOMER_NO AS CUSTOMER_NUMBER
               ,cx.PARCEL_CENTROID_LAT
               ,cx.PARCEL_CENTROID_LON
               ,cx.ROUTE_KEY AS ROUTE_ORDER_KEY
               ,cx.COLLECT_INFO 
               ,cx.SVCODE AS SERVICE_CODE
               ,cx.ROUTE_ID AS ROUTE_NUM
               ,cx.SVCUNQ AS service_unique_ID
               ,cx.ROUTE_DATE AS ROUTE_EXECUTION_DATE
               ,cx.SITE_CD AS HAULING_SITE
               ,cx.LOB_CD AS DIM_COLLECT_LOB_KEY
               ,cx.SUB_LOB_CD AS DIM_COLLECT_SUB_LOB_KEY
               --,SUBSTRING(cx.NEW_SERVICE_TIME,12,8) AS SERVICE_TIME
               ,SERVICE_TIME
               ,cx.VEHICLE_NO AS vehicle_no
               ,cx.WML_ID
               ,REPLACE(HASH(concat(cx.wml_id,'-', to_varchar(cx.CUSTOMER_UNIQUE_NO),'-',cx.ROUTE_ID,'-',cx.ROUTE_DATE)),'-','N')::string as unique_id,                 
       object_construct(
         'customerinfo', object_construct(
                                                    'customerUniqueId',TO_NUMBER(IFNULL(cx.CUSTOMER_UNIQUE_NO,0))::varchar
                                                   ,'customerNumber',IFNULL(cx.CUSTOMER_NO,0)::varchar
                                                   ,'customerLatitude',ROUND(IFNULL(cx.PARCEL_CENTROID_LAT,0),8)::varchar
                                                   ,'customerLongtitude',ROUND(IFNULL(cx.PARCEL_CENTROID_LON,0),8)::varchar
                                         ),
       'ocsServiceinfo', object_construct(
                                                                       'customerOrder',cx.ROUTE_KEY 
                                                                      ,'collectType',cx.COLLECT_INFO
                                                                      ,'serviceCode',cx.SVCODE
                                                                      ,'routeId',cx.ROUTE_ID
                                                                      ,'serviceUniqueId',cx.SVCUNQ
                                                                      ,'serviceDate',cx.ROUTE_DATE
                                                                      ,'lob',cx.LOB_CD
                                                                      ,'subLob',cx.SUB_LOB_CD
                                                                      ,'siteId',cx.SITE_CD
                                        ),
        'videoRequestInfo', object_construct(
                                                                        'videoDuration','20'
                                                                       --,'videoTimeStartInUTC',CONCAT(SUBSTRING(DATEADD(S,-7,concat(ROUTE_EXECUTION_DATE,' ',service_time)),1,10),'T',SUBSTRING(DATEADD(S,-7,concat(ROUTE_EXECUTION_DATE,' ',service_time)),12,8),'Z+0000')
                                                                       ,'videoTimeStartInUTC',CONCAT(SUBSTRING(NEW_SERVICE_TIME,1,10),'T',SUBSTRING(NEW_SERVICE_TIME,12,8),'Z+0000')
                                                                       ,'vehicleId',cx.VEHICLE_NO
                                                       ),         
         'referenceId',UNIQUE_ID::string
       ) as JSON_STRING
	   		,cx.material_category
FROM (
        SELECT ax.*,bx.customer_unique_no,bx.customer_no,bx.SVCODE,bx.SVCUNQ,bx.COLLECT_INFO,bx.material_category
FROM
(
SELECT ax.*,lag(substring(ax.ARM_LIFT_DATETIME,12,8)) OVER(partition by ax.ROUTE_DATE,ax.route_id,ax.ROUTE_KEY order by substring(ax.ARM_LIFT_DATETIME,12,8)) as lag_service_time
                  /*
                  --For lead time (not doing for this sprint but will do in future)
                    ,lead(service_time) OVER(partition by route_execution_date,route_num,route_order_key order by service_time) as lead_service_time
                    ,CONCAT(SUBSTRING(DATEADD(S,-7,concat(ROUTE_EXECUTION_DATE,' ',service_time)),1,10),'T',SUBSTRING(DATEADD(S,-7,concat(ROUTE_EXECUTION_DATE,' ',service_time)),12,8),'Z+0000') as current_time
                    ,lead(case when event_id is null then 'N' else 'Y' end) OVER(partition by route_execution_date,route_num,route_order_key order by service_time)  lead_event_id
                    ,concat(ROUTE_EXECUTION_DATE,' ',service_time) as service_time
                    ,concat(ROUTE_EXECUTION_DATE,' ',lag_service_time) as lag_time
                    ,case when abs(TIMEDIFF(second ,concat(ROUTE_EXECUTION_DATE,' ',service_time),concat(ROUTE_EXECUTION_DATE,' ',lead_service_time) )) > 20 then ''
                          else abs(TIMEDIFF(second ,concat(ROUTE_EXECUTION_DATE,' ',service_time),concat(ROUTE_EXECUTION_DATE,' ',lead_service_time) ))::string end lead_time_diff
                  */
                  ,lag(case when ax.event_id is null then 'N' else 'Y' end) OVER(partition by ax.ROUTE_DATE,ax.route_id,ax.ROUTE_KEY order by substring(ax.ARM_LIFT_DATETIME,12,8))  lag_event_id 
                  ,DATEADD(S,-7,concat(ax.ROUTE_DATE,' ',substring(ax.ARM_LIFT_DATETIME,12,8))) old_srvc_time
                  ,case when abs(TIMEDIFF(second ,concat(ax.ROUTE_DATE,' ',substring(ax.ARM_LIFT_DATETIME,12,8)),concat(ax.ROUTE_DATE,' ',lag_service_time) )) > 7 then ''
                        else abs(TIMEDIFF(second ,concat(ax.ROUTE_DATE,' ',substring(ax.ARM_LIFT_DATETIME,12,8)),concat(ax.ROUTE_DATE,' ',lag_service_time) ))::string end lag_time_diff
                  ,DATEADD(S,CASE WHEN lag_time_diff != '' and lag_event_id = 'Y' THEN -lag_time_diff+1 else -7 end,concat(ax.ROUTE_DATE,' ',substring(ax.ARM_LIFT_DATETIME,12,8))) as NEW_SERVICE_TIME
                  FROM (
                          select distinct wml_id,Concat(IFNULL(ADDRESS_NUMBER,''),' ',IFNULL(STREET_NAME_PRE_DIRECTIONAL,''),' ',IFNULL(STREET_NAME,''),' ',IFNULL(PLACE_NAME,''),' ',IFNULL(STATE_NAME,'')) as PARCEL_ADDRESS
                                ,site_cd,ROUTE_DATE,route_id,ROUTE_KEY,LOB_CD,SUB_LOB_CD,VEHICLE_NO
                                          ,substring(ARM_LIFT_DATETIME,12,8) as service_time,PARCEL_CENTROID_LAT,PARCEL_CENTROID_LON,EVENT_ID,ARM_LIFT_DATETIME
                          from resiaddress_ods_fct_customer_identification_x
                            where --route_execution_date = '2023-05-05' and route_num = 'K5LE' and route_order_key = '195421786' and
                                  TO_DATE(ROUTE_DATE) >= CURRENT_DATE()
                            qualify row_number() over(partition by ROUTE_DATE,route_id,ROUTE_KEY,wml_id, EVENT_ID order by substring(ARM_LIFT_DATETIME,12,8) desc) = 1
                            order by substring(ARM_LIFT_DATETIME,12,8)
                  ) ax
  ) ax
JOIN
(
  select distinct wml_id,ROUTE_ID,SITE_CD,ROUTE_KEY,route_date,SVCODE,SVCUNQ,COLLECT_INFO,customer_unique_no,customer_no,material_category from 
                                    (
                                      select wml_id,customer_unique_no,ROUTE_ID,SITE_CD,ROUTE_KEY,route_date,SVCODE,SVCUNQ,COLLECT_INFO,customer_no,material_category
									  ,SUM(CASE WHEN IFNULL(TRY_TO_NUMBER(EVENT_ID),0) <> 0 THEN 1 else 0 end) count_events, max(total_units) total_units 
                                                from resiaddress_ods_fct_customer_identification_x 
                                      where RESIDENCY_IDENTIFIER = 'SINGLE' and customer_unique_no <> 0 and route_date >= current_date()  
                                      group by 1,2,3,4,5,6,7,8,9,10,11
                                    ) where total_units > count_events
                    QUALIFY ROW_NUMBER() OVER(PARTITION BY wml_id,ROUTE_ID,ROUTE_KEY,route_date ORDER BY wml_id) = 1
) bx 
ON ax.wml_id = bx.wml_id AND ax.route_id = bx.route_id and ax.site_cd = bx.site_cd and ax.route_date = bx.route_date and ax.route_key = bx.route_key
) cx
  QUALIFY ROW_NUMBER() OVER(PARTITION BY cx.WML_ID,cx.ROUTE_ID,cx.ROUTE_KEY,cx.ROUTE_DATE ORDER BY cx.WML_ID) = 1
) dx
/*
LEFT JOIN  resiaddress_ods_event_routes_vw ev 
ON dx.ROUTE_EXECUTION_DATE = TO_DATE(ev.ROUTE_EXEC_SRVC_DIM_DATE_KEY) AND ev.SITE_CD = dx.HAULING_SITE
            AND ev.ROUTE_NUM = dx.ROUTE_NUM
            AND dx.CUSTOMER_UNIQUE_NO = ev.DIM_CUST_KEY
            AND ltrim(rtrim(TEXT))='Not Out / Container Empty' AND POSITIVE_HOC_FLG = 'Y' 
WHERE ev.DIM_CUST_KEY IS NULL 
*/
WHERE UNIQUE_ID NOT IN
            (
                SELECT a.UNIQUE_ID  FROM resiaddress_ods_not_outs a
            )
),

CTE2 AS
(
    ---multifamily
select ax.customer_unique_no
      ,bx.customer_no
      ,ax.parcel_centroid_lat
      ,ax.parcel_centroid_lon
      ,ax.route_key as route_order_key
      ,ax.collect_info
      ,ax.svcode as service_code
      ,ax.route_id as route_num
      ,ax.svcunq as service_unique_id
      ,TO_DATE(ax.arm_lift_datetime) as route_execution_date
      ,ax.site_cd as hauling_site
      ,ax.lob_cd as DIM_COLLECT_LOB_KEY
      ,ax.sub_lob_cd as DIM_COLLECT_SUB_LOB_KEY
      ,substring(ax.arm_lift_datetime,11,9) as SERVICE_TIME
      --,SUBSTRING(CONCAT(DATEADD(S,-7,concat(TO_DATE(ax.arm_lift_datetime),' ',substring(ax.arm_lift_datetime,11,9)))),11,9) as SERVICE_TIME
      ,ax.vehicle_no
      ,ax.wml_id
      ,REPLACE(HASH(concat(ax.wml_id,'-', to_varchar(ax.CUSTOMER_UNIQUE_NO),'-',ax.route_id,'-',TO_DATE(ax.arm_lift_datetime))),'-','N')::string as unique_id
      ,object_construct(
         'customerinfo', object_construct(
                                                    'customerUniqueId',IFNULL(ax.CUSTOMER_UNIQUE_NO,0)::varchar
                                                   ,'customerNumber',IFNULL(bx.customer_no,0)::varchar
                                                   ,'customerLatitude',ROUND(IFNULL(ax.PARCEL_CENTROID_LAT,0),8)::varchar
                                                   ,'customerLongtitude',ROUND(IFNULL(ax.PARCEL_CENTROID_LON,0),8)::varchar
                                         ),
       'ocsServiceinfo', object_construct(
                                                                       'customerOrder',ax.route_key
                                                                      ,'collectType',ax.collect_info
                                                                      ,'serviceCode',ax.svcode
                                                                      ,'routeId',ax.route_id
                                                                      ,'serviceUniqueId',ax.SVCUNQ
                                                                      ,'serviceDate',TO_DATE(ax.arm_lift_datetime)
                                                                      ,'lob',ax.LOB_CD
                                                                      ,'subLob',ax.SUB_LOB_CD
                                                                      ,'siteId',ax.site_cd
                                        ),
        'videoRequestInfo', object_construct(
                                                                        'videoDuration','20'
                                                                       ,'videoTimeStartInUTC',CONCAT(SUBSTRING(DATEADD(S,-7,concat(TO_DATE(ax.arm_lift_datetime),' ',substring(ax.arm_lift_datetime,11,9))),1,10),'T',SUBSTRING(DATEADD(S,-7,concat(TO_DATE(ax.arm_lift_datetime),' ',substring(ax.arm_lift_datetime,11,9))),12,8),'Z+0000')
                                                                       --,'videoTimeStartInUTC',CONCAT(SUBSTRING(NEW_SERVICE_TIME,1,10),'T',SUBSTRING(NEW_SERVICE_TIME,12,8),'Z+0000')
                                                                       ,'vehicleId',vehicle_no
                                                       ),         
         'referenceId',UNIQUE_ID::string
       ) as JSON_STRING
	   ,ax.material_category
from 
(
SELECT  a.wml_id,
        a.ROUTE_ID,
        a.SITE_CD,
        a.ROUTE_KEY,
        a.route_date,
        a.SVCODE,
        a.SVCUNQ,
        a.COLLECT_INFO,
        a.customer_unique_no,
        a.WASTE_TYPE_DESC,
        a.arm_lift_datetime,
        a.lob_cd,
        a.sub_lob_cd,
        a.vehicle_no,
        a.parcel_centroid_lat, 
        a.parcel_centroid_lon,
		b.material_category
     FROM 
(
select distinct xref.wml_id,xref.ROUTE_ID,xref.SITE_CD,xref.ROUTE_KEY,xref.route_date,xref.SVCODE,xref.SVCUNQ,xref.COLLECT_INFO,fcg.customer_unique_no
                ,fcg.WASTE_TYPE_DESC,arm_lift_datetime,lob_cd,sub_lob_cd 
                ,vehicle_no,parcel_centroid_lat, parcel_centroid_lon
  from resiaddress_ods_fct_customer_grouping fcg 
JOIN
(
select distinct wml_id,ROUTE_ID,SITE_CD,ROUTE_KEY,route_date,SVCODE,SVCUNQ,COLLECT_INFO,case when count_events = 0 then 0 else customer_unique_no end as customer_unique_no
                ,customer_no,material_category,arm_lift_datetime,lob_cd,sub_lob_cd,vehicle_no,parcel_centroid_lat, parcel_centroid_lon from 
                                    (
                                      select wml_id,customer_unique_no,ROUTE_ID,SITE_CD,ROUTE_KEY,route_date,SVCODE,SVCUNQ,COLLECT_INFO,customer_no,material_category
                                      ,lob_cd,sub_lob_cd,vehicle_no,max(parcel_centroid_lat) as parcel_centroid_lat,max(parcel_centroid_lon) as parcel_centroid_lon,
                                      SUM(CASE WHEN IFNULL(TRY_TO_NUMBER(EVENT_ID),0)  <> 0 THEN 1 else 0 end) count_events, max(total_units) total_units ,min(ARM_LIFT_DATETIME) as arm_lift_datetime                                            
                                                from resiaddress_ods_fct_customer_identification_x
                                      where RESIDENCY_IDENTIFIER = 'MULTI' and customer_unique_no <> 0 and route_date >= current_date()  
                                      group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14
                                    ) where total_units > count_events 
                    QUALIFY ROW_NUMBER() OVER(PARTITION BY wml_id,route_date,ROUTE_ID,ROUTE_KEY ORDER BY wml_id) = 1
) xref 
ON fcg.source_id = xref.wml_id and xref.customer_unique_no != fcg.customer_unique_no and fcg.WASTE_TYPE_DESC = xref.MATERIAL_CATEGORY
) a
LEFT JOIN resiaddress_ods_fct_customer_identification_x b
ON a.wml_id = b.wml_id and a.route_id = b.route_id and a.route_date = b.route_date and a.route_key = b.route_key and a.customer_unique_no = b.customer_unique_no
where b.wml_id is null --and event_id <> '0'
QUALIFY ROW_NUMBER() OVER(PARTITION BY a.wml_id,a.ROUTE_ID,a.ROUTE_KEY,a.ROUTE_DATE ORDER BY a.CUSTOMER_UNIQUE_NO) <=3
UNION ALL
select distinct xref.wml_id,
                xref.ROUTE_ID,
                xref.SITE_CD,
                xref.ROUTE_KEY,
                xref.route_date,
                xref.SVCODE,
                xref.SVCUNQ,
                xref.COLLECT_INFO,
                xref.customer_unique_no,
                xref.MATERIAL_CATEGORY as WASTE_TYPE_DESC,
                arm_lift_datetime,
                lob_cd,
                sub_lob_cd,
                vehicle_no,
                parcel_centroid_lat, 
                parcel_centroid_lon,
				material_category
  from 
(
select distinct wml_id,ROUTE_ID,SITE_CD,ROUTE_KEY,route_date,SVCODE,SVCUNQ,COLLECT_INFO,customer_unique_no
                ,customer_no,material_category,arm_lift_datetime,lob_cd,sub_lob_cd,vehicle_no,parcel_centroid_lat, parcel_centroid_lon from 
                                    (
                                      select wml_id,customer_unique_no,ROUTE_ID,SITE_CD,ROUTE_KEY,route_date,SVCODE,SVCUNQ,COLLECT_INFO,customer_no,material_category
                                      ,lob_cd,sub_lob_cd,vehicle_no,max(parcel_centroid_lat) as parcel_centroid_lat,max(parcel_centroid_lon) as parcel_centroid_lon,
                                      SUM(CASE WHEN IFNULL(TRY_TO_NUMBER(EVENT_ID),0)  <> 0 THEN 1 else 0 end) count_events, max(total_units) total_units ,min(ARM_LIFT_DATETIME) as arm_lift_datetime                                            
                                                from resiaddress_ods_fct_customer_identification_x 
                                      where RESIDENCY_IDENTIFIER = 'MULTI' and customer_unique_no <> 0  and event_id = 0 and route_date >= current_date()
                                      group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14
                                    ) where total_units > count_events 
                    QUALIFY ROW_NUMBER() OVER(PARTITION BY wml_id,route_date,ROUTE_ID,ROUTE_KEY ORDER BY wml_id) = 1
) xref 
  ) ax
JOIN resiaddress_ods_dim_cust_account_agg bx
        ON ax.wml_id = bx.wml_id and ax.customer_unique_no = bx.last_mas_no
/*
LEFT JOIN  resiaddress_ods_event_routes_vw ev 
ON ax.route_date = TO_DATE(ev.ROUTE_EXEC_SRVC_DIM_DATE_KEY) AND ev.SITE_CD = ax.SITE_CD
            AND ev.ROUTE_NUM = ax.ROUTE_ID
            AND ax.CUSTOMER_UNIQUE_NO = ev.DIM_CUST_KEY
            AND ltrim(rtrim(TEXT))='Not Out / Container Empty' AND POSITIVE_HOC_FLG = 'Y' 
WHERE ev.DIM_CUST_KEY IS NULL 
*/
WHERE UNIQUE_ID not in (select distinct unique_id from resiaddress_ods_not_outs)
order by ax.wml_id
)

SELECT DISTINCT 
                ay.CUSTOMER_UNIQUE_NO::NUMBER(38,0) AS CUSTOMER_UNIQUE_NO,
                ay.CUSTOMER_NUMBER::NUMBER(38,0) AS CUSTOMER_NUMBER,
                ay.PARCEL_CENTROID_LAT::FLOAT AS PARCEL_CENTROID_LAT,
                ay.PARCEL_CENTROID_LON::FLOAT AS PARCEL_CENTROID_LON,
                ay.ROUTE_ORDER_KEY::NUMBER(38,0) AS ROUTE_ORDER_KEY,
                substring(ay.COLLECT_INFO,1,50)::VARCHAR(50) AS COLLECT_INFO,
                ay.SERVICE_CODE::VARCHAR(50) AS SERVICE_CODE,
                ay.ROUTE_NUM::VARCHAR(12) AS ROUTE_NUM,
                ay.SERVICE_UNIQUE_ID::NUMBER(38,0) AS SERVICE_UNIQUE_ID,
                ay.ROUTE_EXECUTION_DATE::DATE AS ROUTE_EXECUTION_DATE,
                ay.HAULING_SITE::VARCHAR(12) AS HAULING_SITE,
                ay.DIM_COLLECT_LOB_KEY::VARCHAR(10) AS DIM_COLLECT_LOB_KEY,
                ay.DIM_COLLECT_SUB_LOB_KEY::VARCHAR(20) AS DIM_COLLECT_SUB_LOB_KEY,
                ay.SERVICE_TIME::VARCHAR(50) AS SERVICE_TIME,  
                ay.VEHICLE_NO::VARCHAR(50) AS VEHICLE_NO,
                ay.WML_ID::VARCHAR(256) AS WML_ID,
                ay.UNIQUE_ID,
                ay.JSON_STRING,
                ay.RESPONSE_RECEIVED,
                ay.VIDEO_STATUS::VARCHAR(256) AS VIDEO_STATUS,
                CURRENT_DATE() AS CREATE_DTM
FROM 
(
    SELECT a.* 
     FROM 
    (
		SELECT ax.* FROM
			(

        SELECT  dx.CUSTOMER_UNIQUE_NO,
                dx.CUSTOMER_NUMBER,
                dx.PARCEL_CENTROID_LAT,
                dx.PARCEL_CENTROID_LON,
                dx.ROUTE_ORDER_KEY,
                dx.COLLECT_INFO,
                dx.SERVICE_CODE,
                dx.ROUTE_NUM,
                dx.SERVICE_UNIQUE_ID,
                dx.ROUTE_EXECUTION_DATE,
                dx.HAULING_SITE,
                dx.DIM_COLLECT_LOB_KEY,
                dx.DIM_COLLECT_SUB_LOB_KEY,
                dx.SERVICE_TIME,  
                dx.VEHICLE_NO,
                dx.WML_ID,
                dx.UNIQUE_ID,
                dx.JSON_STRING,
                NULL AS RESPONSE_RECEIVED,
                NULL AS VIDEO_STATUS,
				dx.MATERIAL_CATEGORY
        FROM CTE as dx where ifnull(dx.PARCEL_CENTROID_LAT,0.00)<>0.00
        UNION ALL
        SELECT  ax.CUSTOMER_UNIQUE_NO,
                ax.CUSTOMER_NO AS CUSTOMER_NUMBER,
                ax.PARCEL_CENTROID_LAT,
                ax.PARCEL_CENTROID_LON,
                ax.ROUTE_ORDER_KEY,
                ax.COLLECT_INFO,
                ax.SERVICE_CODE,
                ax.ROUTE_NUM,
                ax.SERVICE_UNIQUE_ID,
                ax.ROUTE_EXECUTION_DATE,
                ax.HAULING_SITE,
                ax.DIM_COLLECT_LOB_KEY,
                ax.DIM_COLLECT_SUB_LOB_KEY,
                ax.SERVICE_TIME,  
                ax.VEHICLE_NO,
                ax.WML_ID,
                ax.UNIQUE_ID,
                TO_JSON(ax.JSON_STRING) as JSON_STRING,
                NULL as RESPONSE_RECEIVED,
                NULL as VIDEO_STATUS,
				ax.MATERIAL_CATEGORY
        FROM CTE2 as ax where ifnull(ax.PARCEL_CENTROID_LAT,0.00)<>0.00
    
    ) ax
    --logic added to restrict customers to day of service or has service in last 8 weeks. -- 09/11/2023
    JOIN
                (
                    select distinct customer_unique_no, waste_type_desc from
                            (
                            select distinct try_to_number(customer_unique_no::STRING) as customer_unique_no
                                           , MATERIAL_CATEGORY AS waste_type_desc
                                        -- ,UPPER(dayname(route_date)) as dayname 
                            FROM resiaddress_ods_fct_customer_identification_x
                            where route_date >= current_date()-60 --and UPPER(dayname(route_date)) = UPPER(dayname(CURRENT_DATE()))
                                  and route_date <> current_date() and event_id <> '0' AND  customer_unique_no <> '0'
                            
                            INTERSECT 
                            select distinct try_to_number(customer_unique_no) as CUSTOMER_UNIQUE_NO
                                            , waste_type_desc from resiaddress_ods_fct_mas_customer_service_days
                            where UPPER(dayname(CURRENT_DATE())) = SUBSTRING(UPPER(DAY),1,3) AND IFNULL(WASTE_TYPE_DESC,'') <> ''

                            ) xy
                ) b
        ON ax.customer_unique_no = b.customer_unique_no 
           and ax.material_category = b.waste_type_desc
           -- add condition to include only RCY and MSW
        WHERE ax.material_category IN ('RECYCLABLE','MSW')
) a
/*90 min look back logic --9/18/2023*/
WHERE  a.UNIQUE_ID IN (SELECT DISTINCT UNIQUE_ID FROM resiaddress_ods_fct_customer_identification)
QUALIFY ROW_NUMBER() OVER(PARTITION BY a.UNIQUE_ID ORDER BY a.customer_unique_no,a.service_time desc)=1
)ay
JOIN resiaddress_ods_aae_daily_processed_counts byx
ON ay.hauling_site = byx.site_cd
AND ay.route_execution_date = byx.route_date
AND ay.route_order_key = byx.route_key
AND ay.vehicle_no = byx.vehicle_no
AND byx.PERCENTAGE_OF_NOTOUTS_TO_ADDR <=40.00