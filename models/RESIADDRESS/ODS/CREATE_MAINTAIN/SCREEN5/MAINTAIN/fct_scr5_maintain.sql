{{
    config(
        materialized='table'
    )
}}
--final
with resiaddress_ods_fct_scr5_maintain_preprocess as 
(
    select * from {{ ref('fct_scr5_maintain_preprocess') }}
)

select  distinct a.CUSTOMER_UNIQUE_NO,
		a.occurs,
        a.ZONE_ID,
        --a.WML_ID,
        a.SERVICEQTY,
        a.WASTELEVELCATEGORY,
        --a.MASSERVICECODE,
        case when final_status = 'Update' THEN  a.svcode
        else a.MASSERVICECODE END as MASSERVICECODE,
        a.ROUTE_NUM,
        a.SERVICEDAY,
        a.day_of_week,
       -- a.cf_day_seq_num,
        a.CNTRANK,
        a.ROUTE_GROUP_NUM,
        a.ROUT_GROUP_NUM_AGG,
        --a.svcode,
        --a.svroutnumb,
        case when final_status = 'Insert' THEN  a.MASSERVICECODE
        else a.svcode END as svcode,
        case when final_status = 'Insert' THEN a.route_num
        else a.svroutnumb END as svroutnumb,
        a.svcunq,
        --a.svextamt,
        --a.svqnty,
        --a.decode_wastestream,
        --a.ent_matrl_cd,
        --a.ent_matrl_nm,
        a.modify_dt,
        --a.day_of,
        --a.SRVC_DAY_SEQ,
        --a.MNTH_SRVC_OCCUR_CD,
        --a.material_type,
        --a.svcCnt, 
        --a.serv_arr,
        --a.service_cd_arr,
        --a.fr_route_num,
        case when a.final_status in ('Do Nothing --> Not Eligible for Delete'
                                    ,'Do Nothing --> Not Eligible for Update'
                                    ,'Do Nothing --> Not Eligible for Insert'
                                    ,'Do Nothing --> Not Eligible for Insert and Delete'
                                    ) and  svqnty > 1 then 'Do Nothing--> svqnty greater than 1'
             when a.final_status in ('Do Nothing --> Not Eligible for Delete'
                                    ,'Do Nothing --> Not Eligible for Update'
                                    ,'Do Nothing --> Not Eligible for Insert'
                                    ,'Do Nothing --> Not Eligible for Insert and Delete'
                                    ) and fr_route_num is not null  then 'Do Nothing --> Customer is on Real Route and has service in last 180 days'
             when a.final_status in ('Do Nothing --> Not Eligible for Delete'
                                    ,'Do Nothing --> Not Eligible for Update'
                                    ,'Do Nothing --> Not Eligible for Insert'
                                    ,'Do Nothing --> Not Eligible for Insert and Delete'
                                    ,'Do Nothing --> Not Eligible for Update and Insert'
                                    ) and SVEXTAMT > 0
                                      then 'Do Nothing --> Extended Amount is Greater than 0'
             when a.final_status in ('Do Nothing --> Not Eligible for Delete'
                                    ,'Do Nothing --> Not Eligible for Update'
                                    ,'Do Nothing --> Not Eligible for Insert'
                                    ,'Do Nothing --> Not Eligible for Insert and Delete'
                                    ,'Do Nothing --> Not Eligible for Update and Insert'
                                    ) and not equal_null(DAY_OF,DAY_OF_WEEK) and MODIFY_DT is not null  and MODIFY_DT >=  CURRENT_DATE()-180
                                      then 'Do Nothing --> Service Code is Updated in Last 180 days and has different day of service'
             when a.final_status in ('Do Nothing --> Not Eligible for Delete'
                                    ,'Do Nothing --> Not Eligible for Update'
                                    ,'Do Nothing --> Not Eligible for Insert'
                                    ,'Do Nothing --> Not Eligible for Insert and Delete'
                                    ,'Do Nothing --> Not Eligible for Update and Insert'
                                    ) and equal_null(DAY_OF,DAY_OF_WEEK) and MODIFY_DT is not null  and MODIFY_DT >=  CURRENT_DATE()-180
                                      then 'Do Nothing --> Service Code is Updated in Last 180 days and has same day of service'
             when a.final_status in ('Do Nothing --> Not Eligible for Delete'
                                    ,'Do Nothing --> Not Eligible for Update'
                                    ,'Do Nothing --> Not Eligible for Insert'
                                    ,'Do Nothing --> Not Eligible for Insert and Delete'
                                    ,'Do Nothing --> Not Eligible for Update and Insert'
                                    ) then 'Do Nothing since no change in route, day of service, Occurs'     
        else a.final_status end as final_status,
        case when a.Final_reason in ('Do Nothing --> Not Eligible for Delete'
                                    ,'Do Nothing --> Not Eligible for Update'
                                    ,'Do Nothing --> Not Eligible for Insert'
                                    ,'Do Nothing --> Not Eligible for Insert and Delete'
                                    ,'Do Nothing --> Not Eligible for Update and Insert'
                                    ) and  svqnty > 1 then 'Do Nothing--> svqnty greater than 1'
             when a.Final_reason in ('Do Nothing --> Not Eligible for Delete'
                                    ,'Do Nothing --> Not Eligible for Update'
                                    ,'Do Nothing --> Not Eligible for Insert'
                                    ,'Do Nothing --> Not Eligible for Insert and Delete'
                                    ,'Do Nothing --> Not Eligible for Update and Insert'
                                    ) and fr_route_num is not null 
                                     then 'Do Nothing --> Customer is on Real Route and has service in last 180 days'
             when a.Final_reason in ('Do Nothing --> Not Eligible for Delete'
                                    ,'Do Nothing --> Not Eligible for Update'
                                    ,'Do Nothing --> Not Eligible for Insert'
                                    ,'Do Nothing --> Not Eligible for Insert and Delete'
                                    ,'Do Nothing --> Not Eligible for Update and Insert'
                                    ) and SVEXTAMT > 0
                                      then 'Do Nothing --> Extended Amount is Greater than 0'
             when a.Final_reason in ('Do Nothing --> Not Eligible for Delete'
                                    ,'Do Nothing --> Not Eligible for Update'
                                    ,'Do Nothing --> Not Eligible for Insert'
                                    ,'Do Nothing --> Not Eligible for Insert and Delete'
                                    ,'Do Nothing --> Not Eligible for Update and Insert'
                                    ) and not equal_null(DAY_OF,DAY_OF_WEEK) and MODIFY_DT is not null  and MODIFY_DT >=  CURRENT_DATE()-180
                                      then 'Do Nothing --> Service Code is Updated in Last 180 days and has different day of service'
             when a.Final_reason in ('Do Nothing --> Not Eligible for Delete'
                                    ,'Do Nothing --> Not Eligible for Update'
                                    ,'Do Nothing --> Not Eligible for Insert'
                                    ,'Do Nothing --> Not Eligible for Insert and Delete'
                                    ,'Do Nothing --> Not Eligible for Update and Insert'
                                    ) and equal_null(DAY_OF,DAY_OF_WEEK) and MODIFY_DT is not null  and MODIFY_DT >=  CURRENT_DATE()-180
                                      then 'Do Nothing --> Service Code is Updated in Last 180 days and has same day of service'
             when a.Final_reason in ('Do Nothing --> Not Eligible for Delete'
                                    ,'Do Nothing --> Not Eligible for Update'
                                    ,'Do Nothing --> Not Eligible for Insert'
                                    ,'Do Nothing --> Not Eligible for Insert and Delete'
                                    ,'Do Nothing --> Not Eligible for Update and Insert'
                                    ) then 'Do Nothing since no change in route, day of service, Occurs' 
             when upper(a.final_status) in ('DELETE') and not array_contains(svcode::VARIANT, service_cd_arr)
                                       then 'Delete since svcode not in retain list' 
        else a.Final_reason end as Final_reason,
        case when upper(final_status) in ('INSERT','DELETE','UPDATE') then 'Y' ELSE 'N' end as Eligible_flg
FROM 
(
select  distinct a.CUSTOMER_UNIQUE_NO,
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
        a.svcCnt, 
        a.serv_arr,
        a.service_cd_arr,
        a.fr_route_num,
        case when a.final_status in ('Do Nothing --> Not Eligible for Delete','Do Nothing --> Not Eligible for Update','Do Nothing --> Not Eligible for Insert') 
                    then 'Do Nothing--> Not Eligible for Insert/Delete/Update'
        else a.final_status end as final_status,
        case when   a.Final_reason in ('Do Nothing --> Not Eligible for Insert','Do Nothing --> Not Eligible for Update','Do Nothing --> Not Eligible for Delete') 
                    then 'Do Nothing --> Not Eligible for Insert/Update/Delete' 
        else a.Final_reason end as Final_reason,     
        case when upper(final_status) in ('INSERT','DELETE','UPDATE') then 'Y' ELSE 'N' end as Eligible_flg
from resiaddress_ods_fct_scr5_maintain_preprocess a
where final_status IN 
            (
                'Customer is Not Active and Residential','Customer is Not Residential'
                ,'Zone is not configured','Do Nothing --> No service History exists'
                ,'Do Nothing --> Duplicate in Update Process','Do Nothing','Insert','Delete','Update'
            )
UNION ALL 
select  a.CUSTOMER_UNIQUE_NO,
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
        a.svcCnt, 
        a.serv_arr,
        a.service_cd_arr,
        a.fr_route_num,
        case when a.final_status = 'Do Nothing --> Not Eligible for Delete' THEN 'Do Nothing --> Not Eligible for Update and Insert'
             when a.final_status = 'Do Nothing --> Not Eligible for Insert' THEN 'Do Nothing --> Not Eligible for Update'
             when a.final_status = 'Do Nothing --> Not Eligible for Update' THEN 'Do Nothing --> Not Eligible for Insert and Delete'
        else a.final_status end as final_status,
        a.Final_reason,
        case when upper(final_status) in ('INSERT','DELETE','UPDATE') then 'Y' ELSE 'N' end as Eligible_flg
from resiaddress_ods_fct_scr5_maintain_preprocess a
where final_status NOT IN 
            (
                'Customer is Not Active and Residential','Customer is Not Residential'
                ,'Zone is not configured','Do Nothing --> No service History exists'
                ,'Do Nothing','Insert','Delete','Update'
            ) --'Do Nothing --> Duplicate in Update Process', not needed
QUALIFY row_number() OVER(partition by zone_id, customer_unique_no, wastelevelcategory, svcode, route_num order by final_status desc)=1
) a
QUALIFY RANK() OVER(partition by a.CUSTOMER_UNIQUE_NO
                                ,ifnull(a.occurs,'')
                                ,a.ZONE_ID
                                ,ifnull(a.WASTELEVELCATEGORY,'ZZZZ')
                                ,a.MASSERVICECODE
                                ,a.ROUTE_NUM
                                ,a.SERVICEDAY
                                ,a.day_of_week
                                ,a.CNTRANK
                                ,a.ROUTE_GROUP_NUM
                                ,a.ROUT_GROUP_NUM_AGG
                               -- ,ifnull(a.SERVICEQTY,'100')
                               -- ,ifnull(a.svcunq,'100')
                    order by Eligible_flg desc) = 1

        