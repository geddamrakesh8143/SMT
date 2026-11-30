--single family
/*
--validation query
select a.*,c.VENDOR_MEDIA_PAGE from prd_resiaddress.ods.not_outs a
JOIN PRD_3RDEYE.ODS.NOT_OUT_MEDIA b
on a.unique_id = b.TRANSACTIONID
JOIN PRD_3RDEYE.ODS.NOT_OUT_EVENTS c
on b.eventid = c.eventid
where a.hauling_site in (select distinct sitenumber from prd_resiaddress.ods.srm_enabled_sites)
and a.route_execution_date = '2024-01-27'
and c.EVENT_DATE = '2024-01-27'
and b.source_system = 'EADM'
and a.route_num = 'U6J5';
*/

{{
    config(
        materialized='incremental',
        unique_key=['UNIQUE_ID']  
    )
}}

WITH resiaddress_ods_not_outs_preprocess as
(
    select * from {{ ref('not_outs_preprocess') }}
),

resiaddress_ods_not_outs as
(
    select * from {{ source('resiaddress_ods','not_outs') }}
),

resiaddress_ods_aae_daily_processed_counts_preprocess as 
(
    select * from {{ ref('aae_daily_processed_counts_preprocess') }}
)

select ay.CUSTOMER_UNIQUE_NO::NUMBER(38,0) AS CUSTOMER_UNIQUE_NO,
                ay.CUSTOMER_NUMBER::NUMBER(38,0) AS CUSTOMER_NUMBER,
                ay.PARCEL_CENTROID_LAT::FLOAT AS PARCEL_CENTROID_LAT,
                ay.PARCEL_CENTROID_LON::FLOAT AS PARCEL_CENTROID_LON,
                ay.ROUTE_ORDER_KEY::NUMBER(38,0) AS ROUTE_ORDER_KEY,
                ay.COLLECT_INFO::VARCHAR(50) AS COLLECT_INFO,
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
from resiaddress_ods_not_outs_preprocess ay
JOIN resiaddress_ods_aae_daily_processed_counts_preprocess byx
ON ay.hauling_site = byx.site_cd
AND ay.route_execution_date = byx.route_date
AND ay.route_order_key = byx.route_key
AND ay.vehicle_no = byx.vehicle_no
AND byx.PERCENTAGE_OF_NOTOUTS_TO_ADDR <=40.00
AND ay.UNIQUE_ID NOT IN (SELECT DISTINCT UNIQUE_ID FROM resiaddress_ods_not_outs where route_execution_date = CURRENT_DATE()) 