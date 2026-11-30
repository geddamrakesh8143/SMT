{{
    config(
        materialized='table'
    )
}}

with resiaddress_ods_fct_scr5_mas_routes_preprocess3 as 
(
    select * from {{ ref('fct_scr5_mas_routes_preprocess3') }}
),

resiaddress_ods_fct_scr5_svcnt_preprocess4 as 
(
    select * from {{ ref('fct_scr5_svcnt_preprocess4') }}
),

resiaddress_ods_fct_scr5_svccodes_preprocess5 as 
(
    select * from {{ ref('fct_scr5_svccodes_preprocess5') }}
)

select distinct a.CUSTOMER_UNIQUE_NO,
		a.occurs,
        a.ZONE_ID,
        a.WML_ID,
        a.SERVICEQTY,
        a.WASTELEVELCATEGORY,
        a.MASSERVICECODE,
        a.ROUTE_NUM,
        a.SERVICEDAY,
        a.day_of_week,
        a.cf_day_seq_num,
        a.CNTRANK,
        a.ROUTE_GROUP_NUM,
        a.ROUT_GROUP_NUM_AGG,
        a.svcode,
        a.svroutnumb,
        a.svcunq,
        a.svextamt,
        a.svqnty,
        a.decode_wastestream,
        a.ent_matrl_cd,
        a.ent_matrl_nm,
        a.modify_dt,
        a.day_of,
        a.SRVC_DAY_SEQ,
        a.MNTH_SRVC_OCCUR_CD,
        a.material_type,
        a.mas_master_bill_cust_num,
        b.svcCnt, --> svcount>1 should not be updated
        c.serv_arr,
        a.service_cd_arr,
        a.fr_route_num,
        a.agg_routes,
        a.Reason1, 
        a.Reason2, 
        a.Reason3, 
        a.Reason4, 
        a.Reason5,   
        b.Reason6,
        case when a.svextamt >0 then 'Extended Amount Greater than 0' else 'Extended Amount Equals to 0' end as Reason7,
        case when a.svcunq is not null then 'Service UniqueId is not null' else 'Service UniqueId is not null' end as Reason8
from 
resiaddress_ods_fct_scr5_mas_routes_preprocess3 a 
left join resiaddress_ods_fct_scr5_svcnt_preprocess4 b 
on a.customer_unique_no = b.customer_unique_no
and ifnull(a.svcode,'') = ifnull(b.masservicecode,'')
left join resiaddress_ods_fct_scr5_svccodes_preprocess5 c 
on a.customer_unique_no = c.customer_unique_no and a.material_type = c.material_type
