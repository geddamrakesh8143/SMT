{{
    config(
        materialized='table',
    ) 
}}

select DIM_SMART_TRUCK_EVENT_KEY, DIM_SMART_TRUCK_EXCPT_RSN_KEY from (
select 
                nvl(VEHICLE_DIM_ORG_SITE_KEY,'') as VEHICLE_DIM_ORG_SITE_KEY,
                nvl(DIM_SMART_TRUCK_EVENT_KEY,'') as DIM_SMART_TRUCK_EVENT_KEY,
                nvl(DIM_SNAPSHOT_INCIDENT_KEY,'') as DIM_SNAPSHOT_INCIDENT_KEY,
                nvl(DIM_SNAPSHOT_INCIDENT_STATUS_CD_KEY,'') as DIM_SNAPSHOT_INCIDENT_STATUS_CD_KEY,
                nvl(DIM_SMART_TRUCK_EXCPT_RSN_KEY,'') as DIM_SMART_TRUCK_EXCPT_RSN_KEY,
                nvl(DIM_SMART_TRUCK_REVIEWED_EXCPT_RSN_KEY,'') as DIM_SMART_TRUCK_REVIEWED_EXCPT_RSN_KEY,
                nvl(VEHICLE_DIM_COLLECT_LOB_KEY,'') as VEHICLE_DIM_COLLECT_LOB_KEY,
                nvl(RTE_DIM_COLLECT_LOB_KEY,'') as RTE_DIM_COLLECT_LOB_KEY,
                nvl(CUST_DIM_COLLECT_LOB_KEY,'') as CUST_DIM_COLLECT_LOB_KEY,
                nvl(ARM_LIFT_DIM_DATE_KEY,'9999-09-09') as ARM_LIFT_DIM_DATE_KEY,
                nvl(RTE_ID,'') as RTE_ID,
                nvl(ASSOC_CUST_UNIQUE_NO,-99999) as ASSOC_CUST_UNIQUE_NO,
                nvl(SERVICE_NM,'') as SERVICE_NM,
                nvl(SERVICE_CITY_NM,'') as SERVICE_CITY_NM,
                nvl(SERVICE_STATE_CD,'') as SERVICE_STATE_CD,
                nvl(MUNI_CD,'') as MUNI_CD,
                nvl(COUNTY_CD,'') as COUNTY_CD,
                nvl(MATERIAL_CATEGORY,'') as MATERIAL_CATEGORY,
                nvl(MAS_TICKET_NUM,'') as MAS_TICKET_NUM,
                nvl(CUST_CHARGE_FLAG,'') as CUST_CHARGE_FLAG,
                nvl(TICKET_AMT,-999999.9999) as TICKET_AMT,
                nvl(BILLING_DECISION,'') as BILLING_DECISION,
                nvl(EMAIL_NOTIFICATION_FLG,'') as EMAIL_NOTIFICATION_FLG,
                nvl(NUM_OF_EMAIL_SENT,-999999) as NUM_OF_EMAIL_SENT,
                nvl(MAIL_NOTIFICATION_FLG,'') as MAIL_NOTIFICATION_FLG,
                nvl(NUM_OF_MAIL_SENT,-999999) as NUM_OF_MAIL_SENT,
                nvl(ASSOC_CUST_NAME,'') as ASSOC_CUST_NAME,
                nvl(ASSOC_CUST_ADDR,'') as ASSOC_CUST_ADDR,
  				nvl(LIBRARY_NAME,'') as LIBRARY_NAME,
  				nvl(COMPANY_CD,'') as COMPANY_CD,
  				nvl(CUSTOMER_NO,-999999) as CUSTOMER_NO,
                nvl(DIM_PRICE_GROUP_KEY,'') as DIM_PRICE_GROUP_KEY,
  				nvl(INCIDENT_ACTION, '') as INCIDENT_ACTION,
				nvl(DIM_SMART_TRUCK_SRCE_SYSTEM_KEY, '') as DIM_SMART_TRUCK_SRCE_SYSTEM_KEY,
	            nvl(SNAP_CHARGE_REASONING, '') as SNAP_CHARGE_REASONING,
  				nvl(SCHEDULE_DIM_ORG_SITE_KEY,'') as SCHEDULE_DIM_ORG_SITE_KEY,
  				nvl(IMAGE_MEDIA_URL,'') as IMAGE_MEDIA_URL,
  				nvl(VIDEO_MEDIA_URL,'') as VIDEO_MEDIA_URL
from                   
                {{ ref('xform_fct_smart_truck_contam_montrg_1') }} where FCT_ACTION='UPDATE' 
minus

select 
                nvl(VEHICLE_DIM_ORG_SITE_KEY,'') as VEHICLE_DIM_ORG_SITE_KEY,
                nvl(DIM_SMART_TRUCK_EVENT_KEY,'') as DIM_SMART_TRUCK_EVENT_KEY,
                nvl(DIM_SNAPSHOT_INCIDENT_KEY,'') as DIM_SNAPSHOT_INCIDENT_KEY,
                nvl(DIM_SNAPSHOT_INCIDENT_STATUS_CD_KEY,'') as DIM_SNAPSHOT_INCIDENT_STATUS_CD_KEY,
                nvl(DIM_SMART_TRUCK_EXCPT_RSN_KEY,'') as DIM_SMART_TRUCK_EXCPT_RSN_KEY,
                nvl(DIM_SMART_TRUCK_REVIEWED_EXCPT_RSN_KEY,'') as DIM_SMART_TRUCK_REVIEWED_EXCPT_RSN_KEY,
                nvl(VEHICLE_DIM_COLLECT_LOB_KEY,'') as VEHICLE_DIM_COLLECT_LOB_KEY,
                nvl(RTE_DIM_COLLECT_LOB_KEY,'') as RTE_DIM_COLLECT_LOB_KEY,
                nvl(CUST_DIM_COLLECT_LOB_KEY,'') as CUST_DIM_COLLECT_LOB_KEY,
                nvl(ARM_LIFT_DIM_DATE_KEY,'1947-08-15') as ARM_LIFT_DIM_DATE_KEY,
                nvl(RTE_ID,'') as RTE_ID,
                nvl(ASSOC_CUST_UNIQUE_NO,-99999) as ASSOC_CUST_UNIQUE_NO,
                nvl(SERVICE_NM,'') as SERVICE_NM,
                nvl(SERVICE_CITY_NM,'') as SERVICE_CITY_NM,
                nvl(SERVICE_STATE_CD,'') as SERVICE_STATE_CD,
                nvl(MUNI_CD,'') as MUNI_CD,
                nvl(COUNTY_CD,'') as COUNTY_CD,
                nvl(MATERIAL_CATEGORY,'') as MATERIAL_CATEGORY,
                nvl(MAS_TICKET_NUM,'') as MAS_TICKET_NUM,
                nvl(CUST_CHARGE_FLAG,'') as CUST_CHARGE_FLAG,
                nvl(TICKET_AMT,-999999.9999) as TICKET_AMT,
                nvl(BILLING_DECISION,'') as BILLING_DECISION,
                nvl(EMAIL_NOTIFICATION_FLG,'') as EMAIL_NOTIFICATION_FLG,
                nvl(NUM_OF_EMAIL_SENT,-999999) as NUM_OF_EMAIL_SENT,
                nvl(MAIL_NOTIFICATION_FLG,'') as MAIL_NOTIFICATION_FLG,
                nvl(NUM_OF_MAIL_SENT,-999999) as NUM_OF_MAIL_SENT,
                nvl(ASSOC_CUST_NAME,'') as ASSOC_CUST_NAME,
                nvl(ASSOC_CUST_ADDR,'') as ASSOC_CUST_ADDR,
  				nvl(LIBRARY_NAME,'') as LIBRARY_NAME,
  				nvl(COMPANY_CD,'') as COMPANY_CD,
  				nvl(CUSTOMER_NO,-99999) as CUSTOMER_NO,
                nvl(DIM_PRICE_GROUP_KEY,'') as DIM_PRICE_GROUP_KEY,
  				nvl(INCIDENT_ACTION, '') as INCIDENT_ACTION,
				nvl(DIM_SMART_TRUCK_SRCE_SYSTEM_KEY, '') as DIM_SMART_TRUCK_SRCE_SYSTEM_KEY,
	            nvl(SNAP_CHARGE_REASONING, '') as SNAP_CHARGE_REASONING,
  				nvl(SCHEDULE_DIM_ORG_SITE_KEY,'') as SCHEDULE_DIM_ORG_SITE_KEY,
  				nvl(IMAGE_MEDIA_URL,'') as IMAGE_MEDIA_URL,
  				nvl(VIDEO_MEDIA_URL,'') as VIDEO_MEDIA_URL
from {{ source('datamart_operations','fct_smart_truck_contam_montrg') }})



