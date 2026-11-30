{{
    config(
        materialized='table',
    ) 
}}

{% set audit_id = get_audit_id() %}

Select
 A.SMART_TRUCK_OUTBOUND_CUST_STOP_KEY as OUTBOUND_ST_CUSTOMER_STOP_PKEY               
,A.SITE_CD  as SITE_ID          
,cast(A.DIM_CUST_AGRMT_KEY as varchar(255)) as CUSTOMER_UNIQUE_NO        
,A.MAS_LIBRARY_NAME as LIBRARY_NM              
,A.MAS_COMPANY_CD as COMPNY
,A.MAS_CUST_NUM  as CUSTOMER      
,A.CONTAINER_SERIAL_NO as CONTSERIAL         
,A.LAT_NUM as LATITUDE      
,A.LONG_NUM as LONGITUDE
,A.SRVC_CUST_NAME as CUSTOMER_NAME     
,A.SRVC_ADDR1 as ADDRESS_LINE_1
,A.SRVC_ADDR2 as ADDRESS_LINE_2
,A.HOUSE_NUM  as HOUSE_NUMBER             
,A.SRVC_ADDR_CITY_NAME as CITY         
,A.SRVC_ADDR_STATE_CD as STATE            
,A.SRVC_ADDR_ZIP_CD as ZIPCODE
,A.MAS_SRVC_CD as SERVICE_CODE                 
,A.LINE_ITEM_NUM as SERVICE_UNIQUE_ID        
,A.EQPMNT_DESCR as EQDESC        
,A.MATERIAL_CATEGORY as MATERIAL_CATEGORY                                            
,A.EQPMNT_CNT as SERVICE_QUANTITY                                                                          
,A.SERVICE_DESCR as SERVICE_DESC                                                        
,A.CUST_DIM_COLLECT_LOB_KEY as LOB                                                         
,case when B.OUTBOUND_ST_CUSTOMER_STOP_PKEY is null  then A.CREATE_DTM else B.CREATE_DTM   END as CREATE_DTM
,A.MODIFY_DTM  as MODIFY_DTM
,NULL  as DELETE_DTM
,case when B.OUTBOUND_ST_CUSTOMER_STOP_PKEY is null then 'INSERT' else 'UPDATE'   END  as IUD_ACTION
,'{{audit_id}}' as AUDIT_ID
,A.LOAD_VIEW_TYPE as LOAD_VIEW_TYPE
from {{ ref('xform_fct_smart_truck_fct_outbound_ocs') }} A
left join {{ source('3rdeye_ods','outbound_st_customer_stop') }} B  on B.OUTBOUND_ST_CUSTOMER_STOP_PKEY = A.SMART_TRUCK_OUTBOUND_CUST_STOP_KEY and  B.DELETE_DTM is null

union
Select

B.OUTBOUND_ST_CUSTOMER_STOP_PKEY as OUTBOUND_ST_CUSTOMER_STOP_PKEY,
B.SITE_ID as SITE_ID,
cast(B.CUSTOMER_UNIQUE_NO as varchar(255)) as CUSTOMER_UNIQUE_NO,
B.LIBRARY_NM as LIBRARY_NM,
B.COMPNY as COMPNY,
B.CUSTOMER as CUSTOMER,
B.CONTSERIAL as CONTSERIAL,
B.LATITUDE as LATITUDE,
B.LONGITUDE as LONGITUDE,
B.CUSTOMER_NAME as CUSTOMER_NAME,
B.ADDRESS_LINE_1 as ADDRESS_LINE_1,
B.ADDRESS_LINE_2 as ADDRESS_LINE_2,
B.HOUSE_NUMBER as HOUSE_NUMBER,
B.CITY as CITY,
B.STATE as STATE,
B.ZIPCODE as ZIPCODE,
B.SERVICE_CODE as SERVICE_CODE,
B.SERVICE_UNIQUE_ID as SERVICE_UNIQUE_ID,
B.EQDESC as EQDESC,
B.MATERIAL_CATEGORY as MATERIAL_CATEGORY,
B.SERVICE_QUANTITY as SERVICE_QUANTITY,
B.SERVICE_DESC as SERVICE_DESC,
B.LOB as LOB,
B.CREATE_DTM as CREATE_DTM,
B.MODIFY_DTM as MODIFY_DTM,
CURRENT_TIMESTAMP() as DELETE_DTM, 
'DELETE'  as IUD_ACTION,
'{{audit_id}}' as AUDIT_ID,
'deleted' as LOAD_VIEW_TYPE
from {{ source('3rdeye_ods','outbound_st_customer_stop') }} B  
left join  {{ ref('xform_fct_smart_truck_fct_outbound_ocs') }} A on B.OUTBOUND_ST_CUSTOMER_STOP_PKEY = A.SMART_TRUCK_OUTBOUND_CUST_STOP_KEY
where A.SMART_TRUCK_OUTBOUND_CUST_STOP_KEY is null and B.DELETE_DTM is null


