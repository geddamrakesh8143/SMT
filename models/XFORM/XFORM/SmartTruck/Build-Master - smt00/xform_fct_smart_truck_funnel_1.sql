{{
    config(
        materialized='table',
        pre_hook = "UPDATE {{ source('meta_data_monitor', 'JOB_RUN_DETAIL') |upper }} set JOB_STATUS_CODE = 'INPROGRESS' , RUN_START_DTM   = RUN_END_DTM , RUN_END_DTM     = CURRENT_TIMESTAMP where JOB_NAME = 'SMARTTRUCK_FACT_SALES_FUNNEL'",
    ) 
}}

Select
 A.FCT_SMART_TRUCK_FUNNEL_KEY
,case when (NVL(A1.cnt,0) + NVL(A2.cnt,0) + NVL(A3.cnt,0)) > 0 then 1 else 0 end as CALL_MADE_CNT 
,case when MA_CLOSE_WON.ctr>0 then 1 else 0 end MA_CLOSE_WON_CNT
,A.VEHICLE_DIM_ORG_SITE_KEY
,A.DIM_SMART_TRUCK_EVENT_KEY
,A.DIM_SNAPSHOT_INCIDENT_KEY
,A.DIM_SMART_TRUCK_REVIEWED_EXCPT_RSN_KEY
,A.ARM_LIFT_DTM
,A.DIM_SMART_TRUCK_SRCE_SYSTEM_KEY
,A.RTE_DIM_COLLECT_LOB_KEY
,A.VEHICLE_DIM_COLLECT_LOB_KEY
,A.COLLECT_LOB_NAME
,A.SUB_LOB_CD
,A.VEHICLE_NO
,A.RTE_ID
,A.DRIVER_ID
,A.COMPANY_CUST_ID
,A.ASSOC_CUST_UNIQUE_NO
,A.SRVC_CUST_NAME
,A.CUST_STOP
,A.DIM_PRICING_CUST_CLASS_KEY
,A.DIM_SNAPSHOT_INCIDENT_STATUS_CD_KEY
,A.REJECT_RSN
,A.BILL_DECISION
,A.MAS_TICKET_NUM
,A.MAS_AMT
,A.MAS_TICKET_TYPE
,A.INCIDENT_ACTION
,A.SLVT_ASSOC_COMPNY_CD
,A.SLVT_ASSOC_CUST_NBR
,A.SLVT_ASSOC_CUST_UNIQUE_NO
,A.SLVT_ASSOC_CNTNR_NUM
,A.SLVT_ASSOC_CNT
,A.EVENT_CNT
,A.EVENTS_WO_ASSOC_CNT
,A.UNRELIABLE_ASSOC_CNT
,A.QC_REJECT_CNT
,A.DRIVER_BEHAVIOR_EXCLUDE_CNT
,A.OPER_EXCLUDE_CNT
,A.FRANCHISE_EXCLUDE_CNT
,A.NATL_ACCT_EXCLUDE_CNT
,A.OPEN_MKT_EXCLUDE_CNT
,A.OPER_EXCLUDE_ACCEPT_CNT
,A.OTHER_EXCLUDE_CNT
,A.EXTRA_SERVICE_EXLCUSIONS_FLAG
,A.NATIONAL_ACCOUNT
,A.REP_DECISION_CNT
,A.DSG_DECISION_CNT
,A.FUNNEL_CTGRY
,A.SNAP_PROCESSED_DATE
,A.CREATE_DTM
,A.MODIFY_DTM
,A.SCHEDULE_DIM_ORG_SITE_KEY
,case when B.FCT_SMART_TRUCK_FUNNEL_KEY is null then 'INSERT' else 'UPDATE'   END  as FCT_ACTION
from {{ source('datamart_operations','fct_smart_truck_funnel_dtl_load_vw') }}  A
left join {{ source('datamart_operations','fct_smart_truck_funnel_dtl') }} B 
on B.FCT_SMART_TRUCK_FUNNEL_KEY = A.FCT_SMART_TRUCK_FUNNEL_KEY

left join (
select YEAR(Opportunity.CreatedDate) YYYY, MONTH(Opportunity.CreatedDate) MM,
Account.MAS_UNIQUE_ID__C,  count(1) ctr
from  {{ source('salesforce_ods','target_opportunity_vw') }} Opportunity 
  join {{ source('salesforce_ods','target_account_vw') }}  Account on Account.ID= Opportunity.ACCOUNTID
where
    Account.Seek_List_Exclusion_Reason__c = 'Do Not Call List'
   AND Account.National_Account_ID__c is null
   AND Account.OwnerId NOT IN ('00580000004bsQNAAY','00580000004c7KeAAI')
   AND Opportunity.StageName = 'Closed Won'
   And Opportunity.VCR_CODE_3_DIGIT__C = 'ISS'
   group by Account.id,Account.MAS_UNIQUE_ID__C,  Opportunity.CreatedDate
) MA_CLOSE_WON  on MA_CLOSE_WON.MAS_UNIQUE_ID__C = A.ASSOC_CUST_UNIQUE_NO::VARCHAR and
 MA_CLOSE_WON.YYYY=YEAR(convert_timezone('US/Central','UTC', A.ARM_LIFT_DTM))  and 
 MA_CLOSE_WON.MM=MONTH(convert_timezone('US/Central','UTC', A.ARM_LIFT_DTM))
 
left join (

select FCT_SMART_TRUCK_FUNNEL_KEY, NVL(sum(task_count),0) as cnt from {{ source('datamart_operations','fct_smart_truck_funnel_dtl') }}  F
left join (
  select ACCT.id,ACCT.MAS_UNIQUE_ID__C, ACTIVITYDATE,count(1) task_count from {{ source('salesforce_ods','target_task_vw') }} TASK_VW 
  join {{ source('salesforce_ods','target_account_vw') }}  ACCT on ACCT.ID= TASK_VW.ACCOUNTID
  where ACTIVITYDATE between current_date-(365*3) and current_date+7
  AND TASK_VW.Status != 'Not Started'
  group by ACCT.id,ACCT.MAS_UNIQUE_ID__C, ACTIVITYDATE
  ) task_vw on TRY_TO_NUMBER(SUBSTR(F.ASSOC_CUST_UNIQUE_NO,1,15)) = TRY_TO_NUMBER(SUBSTR(task_vw.MAS_UNIQUE_ID__C,1,15))
 group by FCT_SMART_TRUCK_FUNNEL_KEY
having sum(task_count)>0) A1 ON A1.FCT_SMART_TRUCK_FUNNEL_KEY = A.FCT_SMART_TRUCK_FUNNEL_KEY

left join 

(select FCT_SMART_TRUCK_FUNNEL_KEY, NVL(sum(event_count),0) as cnt from {{ source('datamart_operations','fct_smart_truck_funnel_dtl') }}  F
left join (
  select ACCT.id,ACCT.MAS_UNIQUE_ID__C, ACTIVITYDATE,count(1) event_count from  {{ source('salesforce_ods','target_event_vw') }} EVENT_VW 
  join {{ source('salesforce_ods','target_account_vw') }}  ACCT on ACCT.ID= EVENT_VW.ACCOUNTID
  where ACTIVITYDATE between current_date-(365*3) and current_date+8
  group by ACCT.id,ACCT.MAS_UNIQUE_ID__C, ACTIVITYDATE
  ) EVENT_VW on TRY_TO_NUMBER(SUBSTR(F.ASSOC_CUST_UNIQUE_NO,1,15)) = TRY_TO_NUMBER(SUBSTR(EVENT_VW.MAS_UNIQUE_ID__C,1,15))
 group by FCT_SMART_TRUCK_FUNNEL_KEY) A2 ON A2.FCT_SMART_TRUCK_FUNNEL_KEY = A.FCT_SMART_TRUCK_FUNNEL_KEY

 left join

   (select FCT_SMART_TRUCK_FUNNEL_KEY, NVL(sum(task_count),0) as cnt from {{ source('datamart_operations','fct_smart_truck_funnel_dtl') }}  F
left join (
  select ACCT.id,ACCT.MAS_UNIQUE_ID__C, opp_vw.CreatedDate,count(1) task_count from  {{ source('salesforce_ods','target_opportunity_vw') }} OPP_VW 
  join {{ source('salesforce_ods','target_account_vw') }}  ACCT on ACCT.ID= OPP_VW.ACCOUNTID
  where opp_vw.CreatedDate between current_date-(365*3) and current_date+8
  group by ACCT.id,ACCT.MAS_UNIQUE_ID__C,  opp_vw.CreatedDate
 ) OPP_VW on TRY_TO_NUMBER(SUBSTR(F.ASSOC_CUST_UNIQUE_NO,1,15)) = TRY_TO_NUMBER(SUBSTR(OPP_VW.MAS_UNIQUE_ID__C,1,15))
 group by FCT_SMART_TRUCK_FUNNEL_KEY) A3 ON A3.FCT_SMART_TRUCK_FUNNEL_KEY = A.FCT_SMART_TRUCK_FUNNEL_KEY
 



