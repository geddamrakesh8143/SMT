/*
Validations performed as part of this code: 
****Zone Configuration
****Event History
****Active customer or Not
*/

{{
    config(
        materialized='table'
    )
}}

with presentation_resiaddress_dim_customer_mas_vw as 
(
    select * from {{ source('presentation_resiaddress', 'dim_customer_mas_vw') }}
),

presentation_resiaddress_dim_customer_mas_srvc_ds_vw as 
(
    select * from {{ source('presentation_resiaddress', 'dim_customer_mas_srvc_ds_vw') }}
),

presentation_resiaddress_dim_customer_mas_config_vw as 
(
    select * from {{ source('presentation_resiaddress', 'dim_customer_mas_config_vw') }}
),

mas_ods_customer as 
(
    select * from {{ source('mas_ods', 'customer') }}
)

select
        TO_NUMBER(b.customer_unique_no) AS CUSTOMER_UNIQUE_NO,
		a.occurs,
        b.ZONE_ID,
        b.WML_ID,
        '1' as SERVICEQTY,
        a.WASTELEVELCATEGORY,
        a.MASSERVICECODE,
        a.ROUTE_NUM,
        a.SERVICEDAY,
        CASE when a.serviceDay = 'Mon' then 'MONDAY'
            when a.serviceDay = 'Tue' then 'TUESDAY'
            when a.serviceDay = 'Wed' then 'WEDNESDAY'
            when a.serviceDay = 'Thu' then 'THURSDAY'
            when a.serviceDay = 'Fri' then 'FRIDAY'
            when a.serviceDay = 'Sat' then 'SATURDAY'
            when a.serviceDay = 'Sun' then 'SUNDAY'
        end as day_of_week,
        a.cf_day_seq_num,
        a.CNTRANK,
        a.ROUTE_GROUP_NUM,
        a.ROUT_GROUP_NUM_AGG,
        cv.mas_master_bill_cust_num,
        case when a.wml_id is null then 'No Service Exists Based on Event History' Else 'Service History Exists' END AS Reason1, 
        case when b.wml_id is not null  and cv.zone_id is null then 'Zone is not configured' else 'Zone is Configured' end as Reason2, --- -2 --> Zone is not configured
        case when b.wml_id is not null  and cv.zone_id is not null and c.customer_unique_no is not null and c.customer_id <> 'R' and b.pda_type_desc = 'ACTIVE' then 'Customer is not residential and Active' --date_started >= date_cancelled
             when b.wml_id is not null  and cv.zone_id is not null and c.customer_unique_no is not null and c.customer_id <> 'R' and  b.pda_type_desc <> 'ACTIVE' then 'Customer is not residential and not Active' --date_started < date_cancelled
             when b.wml_id is not null  and cv.zone_id is not null and c.customer_unique_no is not null and c.customer_id = 'R' and  b.pda_type_desc = 'ACTIVE'  then 'Customer is Residential active' --date_started >= date_cancelled
             when b.wml_id is not null  and cv.zone_id is not null and c.customer_unique_no is not null and c.customer_id = 'R' and b.pda_type_desc <> 'ACTIVE' then 'Customer is Residential and not active'  --date_started < date_cancelled
             else 'Customer is not active' end as Reason3 --- -3 --> Customer is not active or not residential
        from presentation_resiaddress_dim_customer_mas_vw b 
        left join presentation_resiaddress_dim_customer_mas_srvc_ds_vw a on a.wml_id = b.wml_id
        left join presentation_resiaddress_dim_customer_mas_config_vw cv on b.zone_id = cv.zone_id and cv.ROUTE_CONFIG_ACTIVE = 'Y'
        left join mas_ods_customer c on b.CUSTOMER_UNIQUE_NO = c.customer_unique_no --and customer_id = 'R' and date_started >= date_cancelled
        where b.customer_unique_no <> '0' 