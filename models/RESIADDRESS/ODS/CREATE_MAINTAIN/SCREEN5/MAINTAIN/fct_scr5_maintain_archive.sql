{{
    config(
        materialized='incremental',
        post_hook="DELETE FROM {{ source('resiaddress_ods', 'fct_scr5_maintain_archive') }}
                    where ifnull(TO_DATE(Insert_timestamp),'1900-01-01') <= CURRENT_DATE()-90"
    )
}}

with resiaddress_ods_fct_scr5_maintain as 
(
    select * from {{ ref('fct_scr5_maintain') }}
)

select distinct 
        Replace(Replace(Replace(Replace(CURRENT_TIMESTAMP(),'-',''),':',''),'.',''),' ','') Group_key,
        a.CUSTOMER_UNIQUE_NO,
		a.occurs,
        a.ZONE_ID,
        a.SERVICEQTY,
        a.WASTELEVELCATEGORY,
        a.MASSERVICECODE,
        a.ROUTE_NUM,
        a.SERVICEDAY,
        a.day_of_week,
        a.CNTRANK,
        a.ROUTE_GROUP_NUM,
        a.ROUT_GROUP_NUM_AGG,
        a.svcode,
        a.svroutnumb,
        a.svcunq,
        a.final_status,
        a.Final_reason,
        a.Eligible_flg,
        CURRENT_TIMESTAMP() as Insert_timestamp
from resiaddress_ods_fct_scr5_maintain a
