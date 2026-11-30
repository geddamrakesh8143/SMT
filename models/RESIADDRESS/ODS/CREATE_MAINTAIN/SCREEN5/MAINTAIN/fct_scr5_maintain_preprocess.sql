{{
    config(
        materialized='table'
    )
}}

with resiaddress_ods_fct_scr5_phase1_preprocess4 as 
(
    select REPLACE(
    HASH(
        concat
            (
                lower(IFNULL(CUSTOMER_UNIQUE_NO::STRING,'0'))::STRING
                ,lower(ifnull(occurs::STRING,''))::STRING
                ,lower(ifnull(zone_id::STRING,''))::STRING
                --,lower(ifnull(wml_id::STRING,''))::STRING
                ,lower(ifnull(serviceqty::STRING,''))::STRING
                ,lower(ifnull(wastelevelcategory::STRING,''))::STRING
                ,lower(ifnull(masservicecode::STRING,''))::STRING
                ,lower(ifnull(route_num::STRING,''))::STRING
                ,lower(ifnull(serviceday::STRING,''))::STRING
                ,lower(ifnull(day_of_week::STRING,''))::STRING
                ,lower(ifnull(cf_day_seq_num::STRING,''))::STRING
                ,lower(ifnull(cntrank::STRING,''))::STRING
                ,lower(ifnull(route_group_num::STRING,''))::STRING
                ,lower(ifnull(rout_group_num_agg::STRING,''))::STRING
                ,lower(ifnull(svcode::STRING,''))::STRING
                ,lower(ifnull(svroutnumb::STRING,''))::STRING
                ,lower(ifnull(svcunq::STRING,''))::STRING
                ,lower(ifnull(svextamt::STRING,'0.00'))::STRING
                ,lower(ifnull(svqnty::STRING,'1.00'))::STRING
                ,lower(ifnull(decode_wastestream::STRING,''))::STRING
                ,lower(ifnull(ent_matrl_cd::STRING,''))::STRING
                ,lower(ifnull(ent_matrl_nm::STRING,''))::STRING
                ,lower(ifnull(modify_dt::STRING,''))::STRING
                ,lower(ifnull(day_of::STRING,''))::STRING
                ,lower(ifnull(srvc_day_seq::STRING,''))::STRING
                ,lower(ifnull(mnth_srvc_occur_cd::STRING,''))::STRING
                ,lower(ifnull(material_type::STRING,''))::STRING
                ,lower(ifnull(svccnt::STRING,''))::STRING
                ,lower(ifnull(serv_arr::STRING,''))::STRING
                ,lower(ifnull(service_cd_arr::STRING,''))::STRING
                ,lower(ifnull(mas_master_bill_cust_num::STRING,''))::STRING
            )
        ),'-','N'
) AS HASH_KEY, * from {{ ref('fct_scr5_phase1_preprocess4') }}
),

CTE_UPDATE AS 
(
    select CUSTOMER_UNIQUE_NO,
		occurs,
        ZONE_ID,
        WML_ID,
        SERVICEQTY,
        WASTELEVELCATEGORY,
        MASSERVICECODE,
        ROUTE_NUM,
        SERVICEDAY,
        day_of_week,
        cf_day_seq_num,
        CNTRANK,
        ROUTE_GROUP_NUM,
        ROUT_GROUP_NUM_AGG,
        svcode,
        svroutnumb,
        svcunq,
        svextamt,
        svqnty,
        decode_wastestream,
        ent_matrl_cd,
        ent_matrl_nm,
        modify_dt,
        day_of,
        SRVC_DAY_SEQ,
        MNTH_SRVC_OCCUR_CD,
        material_type,
        svcCnt, 
        serv_arr,
        service_cd_arr,
        fr_route_num,
        mas_master_bill_cust_num,
        Reason2,
        Reason3,
        Reason1,
        Reason5,
        hash_key,
        case when Reason2  ilike '%Zone is not Configured%' then 'Do Nothing --> Zone is Not Configured' 
               when REASON3  ilike '%Customer is Not Residential%' then 'Do Nothing --> Customer is Not Residential'
               when REASON3  ilike '%Customer is not active%' then 'Do Nothing --> Customer is Not Active'
               when Reason3  ilike '%Customer is Residential and not active%' then 'Do Nothing --> Customer is Not Active and Residential'
               when Reason1  ilike '%No Service Exists Based on Event History%' then 'Do Nothing --> No service History exists'
               when Reason5  ilike '%Records with No Service Codes in MAS%'  then 'Do Nothing--> No service codes to update'
               --when reason7 not ilike  '%Extended Amount Equals to 0%' then 'Do Nothing--> Extended Amount Greater than 0'
               when SVQNTY = 1 and svcunq is not null 
                        and array_contains(svcode::VARIANT, service_cd_arr) 
                        and not equal_null(route_num, svroutnumb) 
                        and (
                                equal_null(CF_DAY_SEQ_NUM, SRVC_DAY_SEQ) or svcCnt = 1 
                            )
                        and (
                              coalesce(modify_dt,'0001-01-01') < current_date - 180 
                            )
                        and ifnull(agg_routes,'') = ''
                        and svextamt = 0 then 'Update Route Num and Retain Service Codes as extended Amount is 0 and svqnty is 1 and dont have Route service in Last 180 days and Not Modified in last 180days'
                --2       
                when SVQNTY = 1 and svcunq is not null
                        and array_contains(svcode::VARIANT, service_cd_arr)
                        and not equal_null(route_num, svroutnumb)
                        and (
                                equal_null(CF_DAY_SEQ_NUM, SRVC_DAY_SEQ) or svcCnt = 1 
                            )
                        and equal_null(day_of, DAY_OF_WEEK) and equal_null(CF_DAY_SEQ_NUM, SRVC_DAY_SEQ)
                        and ifnull(agg_routes,'') = ''
                        and svextamt = 0 then 'Update Route Num and Retain Service Codes as extended Amount is 0 and svqnty is 1 and dont have Route service in Last 180 days and day of Week is Matching'
                when SVQNTY = 1 and svcunq is not null
                        and array_contains(svcode::VARIANT, service_cd_arr)
                        and not equal_null(ifnull(occurs,'W'), MNTH_SRVC_OCCUR_CD)
                        and ent_matrl_cd in ('RECYM', 'GWYM','BULK')                           
                        and length(ifnull(occurs,'N')) = 1
                        and length(ifnull(mnth_srvc_occur_cd,'N')) = 1 
                        and coalesce(modify_dt,'0001-01-01') < current_date - 180
                        and ifnull(agg_routes,'') = ''
                        and svextamt = 0 then 'Update and Retain Service Codes for RCY and GW Material codes as Occurs is Not Matching and Not Modified in Last 180 days'
                when SVQNTY = 1 and svcunq is not null
                        and array_contains(svcode::VARIANT, service_cd_arr)
                        and not equal_null(ifnull(occurs,'W'), MNTH_SRVC_OCCUR_CD)
                        and ent_matrl_cd in ('RECYM', 'GWYM','BULK')                           
                        and length(ifnull(occurs,'N')) = 1
                        and length(ifnull(mnth_srvc_occur_cd,'N')) = 1
                        and equal_null(day_of, DAY_OF_WEEK)and equal_null(CF_DAY_SEQ_NUM, SRVC_DAY_SEQ)
                        and ifnull(agg_routes,'') = ''
                        and svextamt = 0 then 'Update and Retain Service Codes for RCY and GW Material Codes as Occurs is Not Matching and Day of Service is Matching'
                when SVQNTY = 1 and svcunq is not null
                        and service_cd_arr is null
                        and not equal_null(route_num, svroutnumb)
                        and (
                                equal_null(CF_DAY_SEQ_NUM, SRVC_DAY_SEQ) or svcCnt = 1 
                            )
                        and coalesce(modify_dt,'0001-01-01') < current_date - 180
                        and ifnull(agg_routes,'') = ''
                        and svextamt = 0 then 'Update Route Num and Dont Retain Service Codes as extended Amount is 0 and svqnty is 1 and dont have Route service in Last 180 days and Not Modified in last 180days'
                when SVQNTY = 1 and svcunq is not null
                        and service_cd_arr is null
                        and not equal_null(route_num, svroutnumb)
                        and (
                                equal_null(CF_DAY_SEQ_NUM, SRVC_DAY_SEQ) or svcCnt = 1
                            ) 
                        and equal_null(day_of, DAY_OF_WEEK) and equal_null(CF_DAY_SEQ_NUM, SRVC_DAY_SEQ)
                        and ifnull(agg_routes,'') = ''
                        and svextamt = 0 then 'Update Route Num and Dont Retain Service Codes as extended Amount is 0 and svqnty is 1 and dont have Route service in Last 180 days and day of Week is Matching'
                when SVQNTY = 1 and svcunq is not null
                        and service_cd_arr is null
                        and not equal_null(ifnull(occurs,'W'), MNTH_SRVC_OCCUR_CD)
                        and ent_matrl_cd in ('RECYM', 'GWYM','BULK')                           
                        and length(ifnull(occurs,'N')) = 1
                        and length(ifnull(mnth_srvc_occur_cd,'N')) = 1
                        and coalesce(modify_dt,'0001-01-01') < current_date - 180
                        and ifnull(agg_routes,'') = ''
                        and svextamt = 0 then 'Update and Dont Retain Service Codes for RCY and GW Material codes as Occurs is Not Matching and Not Modified in Last 180 days'
                 when SVQNTY = 1 and svcunq is not null
                        and service_cd_arr is null
                        and not equal_null(ifnull(occurs,'W'), MNTH_SRVC_OCCUR_CD)
                        and ent_matrl_cd in ('RECYM', 'GWYM','BULK')                           
                        and length(ifnull(occurs,'N')) = 1
                        and length(ifnull(mnth_srvc_occur_cd,'N')) = 1
                        and equal_null(day_of, DAY_OF_WEEK) and equal_null(CF_DAY_SEQ_NUM, SRVC_DAY_SEQ)
                        and ifnull(agg_routes,'') = ''
                        and svextamt = 0 then 'Update and Dont Retain Service Codes for RCY and GW Material Codes as Occurs is Not Matching and Day of Service is Matching'
                 else 'Do Nothing --> Not Eligible for Update' end as Final_reason,
   Case when final_reason ilike 'Update%' then 'Update'
        when final_reason ilike 'Insert%' then 'Insert'
        when final_reason ilike 'Delete%' then 'Delete'
   else final_reason end as final_status
  ,row_number() OVER (PARTITION by zone_id, customer_unique_no, wastelevelcategory, svcode, route_num,final_status ORDER BY customer_unique_no) as final_reasx
from resiaddress_ods_fct_scr5_phase1_preprocess4
),

CTE_INSERT AS 
(
    select CUSTOMER_UNIQUE_NO,
		occurs,
        ZONE_ID,
        WML_ID,
        SERVICEQTY,
        WASTELEVELCATEGORY,
        MASSERVICECODE,
        ROUTE_NUM,
        SERVICEDAY,
        day_of_week,
        cf_day_seq_num,
        CNTRANK,
        ROUTE_GROUP_NUM,
        ROUT_GROUP_NUM_AGG,
        svcode,
        svroutnumb,
        svcunq,
        svextamt,
        svqnty,
        decode_wastestream,
        ent_matrl_cd,
        ent_matrl_nm,
        modify_dt,
        day_of,
        SRVC_DAY_SEQ,
        MNTH_SRVC_OCCUR_CD,
        material_type,
        svcCnt, 
        serv_arr,
        service_cd_arr,
        fr_route_num,
        mas_master_bill_cust_num,
        Reason2,
        Reason3,
        Reason1,
        Reason5,
        hash_key,
        case when Reason2  ilike '%Zone is not Configured%' then 'Do Nothing --> Zone is Not Configured' 
               when REASON3  ilike '%Customer is Not Residential%' then 'Do Nothing --> Customer is Not Residential'
               when REASON3  ilike '%Customer is not active%' then 'Do Nothing --> Customer is Not Active'
               when Reason3  ilike '%Customer is Residential and not active%' then 'Do Nothing --> Customer is Not Active and Residential'
               when Reason1  ilike '%No Service Exists Based on Event History%' then 'Do Nothing --> No service History exists'
               when (
                      svcunq is null and mas_master_bill_cust_num is not null
                      and (
                            service_cd_arr is null or array_contains(masservicecode::VARIANT, service_cd_arr) 
                          )
                    )
                       and svextamt > 0  then 'Insert as svunq is null and extended amount greater than 0'                        
                 when svcunq is not null 
                       and not equal_null(svcode, masservicecode) 
                       and array_contains(masservicecode::VARIANT, service_cd_arr) 
                       and not array_contains(masservicecode::VARIANT, serv_arr) 
                       and not array_contains(svcode::VARIANT, service_cd_arr)
                       and mas_master_bill_cust_num is not null
                       and svextamt > 0 then 'Insert as we have to retain service code'
                when (
                       svcunq is null and mas_master_bill_cust_num is not null
                       and (
                            service_cd_arr is null or array_contains(masservicecode::VARIANT, service_cd_arr) 
                          )
                     )
                       and ifnull(agg_routes,'') = ''
                       and coalesce(modify_dt,'0001-01-01') < current_date - 180 then 'Insert as svunq is null and Not modified in last 180 days'
                when svcunq is not null
                       and not equal_null(svcode, masservicecode) 
                       and array_contains(masservicecode::VARIANT, service_cd_arr) 
                       and not array_contains(masservicecode::VARIANT, serv_arr) 
                       and not array_contains(svcode::VARIANT, service_cd_arr)
                       and mas_master_bill_cust_num is not null
                       and ifnull(agg_routes,'') = ''
                       and coalesce(modify_dt,'0001-01-01') < current_date - 180 then 'Insert as svunq is not null and svcode is not matching and Not modified in last 180 days'
                else 'Do Nothing --> Not Eligible for Insert' end as Final_reason,
   Case when final_reason ilike 'Update%' then 'Update'
        when final_reason ilike 'Insert%' then 'Insert'
        when final_reason ilike 'Delete%' then 'Delete'
   else final_reason end as final_status
  ,row_number() OVER (PARTITION by zone_id, customer_unique_no, wastelevelcategory, svcode, route_num,final_status ORDER BY customer_unique_no) as final_reasx
from resiaddress_ods_fct_scr5_phase1_preprocess4 
--where hash_key in (select distinct hash_key from CTE_UPDATE where Final_reason not in ('Update') )
),

CTE_DELETE AS 
(
    select CUSTOMER_UNIQUE_NO,
		occurs,
        ZONE_ID,
        WML_ID,
        SERVICEQTY,
        WASTELEVELCATEGORY,
        MASSERVICECODE,
        ROUTE_NUM,
        SERVICEDAY,
        day_of_week,
        cf_day_seq_num,
        CNTRANK,
        ROUTE_GROUP_NUM,
        ROUT_GROUP_NUM_AGG,
        svcode,
        svroutnumb,
        svcunq,
        svextamt,
        svqnty,
        decode_wastestream,
        ent_matrl_cd,
        ent_matrl_nm,
        modify_dt,
        day_of,
        SRVC_DAY_SEQ,
        MNTH_SRVC_OCCUR_CD,
        material_type,
        svcCnt, 
        serv_arr,
        service_cd_arr,
        fr_route_num,
        mas_master_bill_cust_num,
        Reason2,
        Reason3,
        Reason1,
        Reason5,
        hash_key,
        case when Reason2  ilike '%Zone is not Configured%' then 'Do Nothing --> Zone is Not Configured' 
               when REASON3  ilike '%Customer is Not Residential%' then 'Do Nothing --> Customer is Not Residential'
               when REASON3  ilike '%Customer is not active%' then 'Do Nothing --> Customer is Not Active'
               when Reason3  ilike '%Customer is Residential and not active%' then 'Do Nothing --> Customer is Not Active and Residential'
               when Reason1  ilike '%No Service Exists Based on Event History%' then 'Do Nothing --> No service History exists'
               when WASTELEVELCATEGORY = decode_wastestream
                      and not array_contains(svcode::VARIANT, service_cd_arr) 
                      and service_cd_arr is not null
                      and equal_null(CF_DAY_SEQ_NUM, SRVC_DAY_SEQ)
                      and svqnty = 1
                      and svcunq is not null
                      and coalesce(modify_dt,'0001-01-01') < current_date - 180
                      and ifnull(agg_routes,'') = ''
                      and SVEXTAMT = 0 then 'Delete as svcode is not matching and Not modified in last 180 days'
                when WASTELEVELCATEGORY = decode_wastestream
                      and not array_contains(svcode::VARIANT, service_cd_arr) 
                      and service_cd_arr is not null
                      and equal_null(CF_DAY_SEQ_NUM, SRVC_DAY_SEQ)
                      and svqnty = 1
                      and svcunq is not null
                      and equal_null(day_of, DAY_OF_WEEK)
                      and ifnull(agg_routes,'') = ''
                      and SVEXTAMT = 0  then 'Delete since svcode not in retain list'
                  else 'Do Nothing --> Not Eligible for Delete' end as Final_reason,
   Case when final_reason ilike 'Update%' then 'Update'
        when final_reason ilike 'Insert%' then 'Insert'
        when final_reason ilike 'Delete%' then 'Delete'
   else final_reason end as final_status
  ,row_number() OVER (PARTITION by zone_id, customer_unique_no, wastelevelcategory, svcode, route_num,final_status ORDER BY customer_unique_no) as final_reasx
from resiaddress_ods_fct_scr5_phase1_preprocess4 
/*
where  hash_key IN  (
            SELECT DISTINCT HASH_KEY 
            FROM 
            (
                select * from 
                (
                select distinct HASH_KEY,FINAL_STATUS from CTE_UPDATE 
                where HASH_KEY IN (select distinct hash_key from CTE_UPDATE where  Final_reason not in ('Update'))
                AND HASH_KEY  IN (select distinct hash_key from CTE_INSERT  where Final_reason  in ('Insert'))
                UNION
                SELECT DISTINCT HASH_KEY,FINAL_STATUS FROM CTE_INSERT where HASH_KEY IN (select distinct hash_key from CTE_UPDATE where Final_reason not in ('Insert'))
                ) x 
                -- QUALIFY ROW_NUMBER() OVER( PARTITION BY HASH_KEY ORDER BY case when upper(final_status) in ('INSERT','DELETE','UPDATE') then 'Y' ELSE 'N' end desc )=1

            ) x 

)
*/
),

CX AS 
    (
        SELECT * FROM CTE_UPDATE where  Final_Status in ('Update') 
        UNION ALL
        SELECT * FROM CTE_INSERT where  Final_Status in ('Insert')
        UNION ALL
        SELECT * FROM CTE_DELETE where  Final_Status in ('Delete')
    ),

CY AS 
    (
        SELECT * FROM CTE_UPDATE where  Final_Status not in ('Update') 
        UNION ALL
        SELECT * FROM CTE_INSERT where  Final_Status not in ('Insert')
        UNION ALL
        SELECT * FROM CTE_DELETE where  Final_Status not in ('Delete') 
    )  


select  a.CUSTOMER_UNIQUE_NO,
		a.occurs,
        a.ZONE_ID,
        a.WML_ID,
        a.SERVICEQTY,
        a.WASTELEVELCATEGORY,
        --case when final_status = 'Update' THEN  a.svcode
        --else a.MASSERVICECODE END as MASSERVICECODE,
        a.MASSERVICECODE,
        a.ROUTE_NUM,
        a.SERVICEDAY,
        a.day_of_week,
        a.cf_day_seq_num,
        a.CNTRANK,
        a.ROUTE_GROUP_NUM,
        a.ROUT_GROUP_NUM_AGG,
        --case when final_status = 'Insert' THEN  a.MASSERVICECODE
        --else a.svcode END as svcode,
        a.svcode,
        --case when final_status = 'Insert' THEN a.route_num
        --else a.svroutnumb END as svroutnumb,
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
        a.mas_master_bill_cust_num,
        a.final_status,
        a.Final_reason,
        a.HASH_KEY,
        
from 
(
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
        a.mas_master_bill_cust_num,
        case when a.final_status ilike 'Update%' and final_reasx > 1 then 'Do Nothing --> Duplicate in Update Process'
             else a.final_status end as final_status,
        case when a.Final_reason ilike 'Update%' and final_reasx > 1 then 'Do Nothing --> Duplicate in Update Process'
             else a.Final_reason end as Final_reason,
        a.HASH_KEY
FROM 
(

    SELECT CUSTOMER_UNIQUE_NO,
		occurs,
        ZONE_ID,
        WML_ID,
        SERVICEQTY,
        WASTELEVELCATEGORY,
        MASSERVICECODE,
        ROUTE_NUM,
        SERVICEDAY,
        day_of_week,
        cf_day_seq_num,
        CNTRANK,
        ROUTE_GROUP_NUM,
        ROUT_GROUP_NUM_AGG,
        svcode,
        svroutnumb,
        svcunq,
        svextamt,
        svqnty,
        decode_wastestream,
        ent_matrl_cd,
        ent_matrl_nm,
        modify_dt,
        day_of,
        SRVC_DAY_SEQ,
        MNTH_SRVC_OCCUR_CD,
        material_type,
        svcCnt, 
        serv_arr,
        service_cd_arr,
        fr_route_num,
        mas_master_bill_cust_num,
        Reason2,
        Reason3,
        Reason1,
        Reason5,
        hash_key,
        final_status,
        final_reason,
        final_reasx
    FROM CX 
    UNION ALL 
    SELECT CUSTOMER_UNIQUE_NO,
		occurs,
        ZONE_ID,
        WML_ID,
        SERVICEQTY,
        WASTELEVELCATEGORY,
        MASSERVICECODE,
        ROUTE_NUM,
        SERVICEDAY,
        day_of_week,
        cf_day_seq_num,
        CNTRANK,
        ROUTE_GROUP_NUM,
        ROUT_GROUP_NUM_AGG,
        svcode,
        svroutnumb,
        svcunq,
        svextamt,
        svqnty,
        decode_wastestream,
        ent_matrl_cd,
        ent_matrl_nm,
        modify_dt,
        day_of,
        SRVC_DAY_SEQ,
        MNTH_SRVC_OCCUR_CD,
        material_type,
        svcCnt, 
        serv_arr,
        service_cd_arr,
        fr_route_num,
        mas_master_bill_cust_num,
        Reason2,
        Reason3,
        Reason1,
        Reason5,
        hash_key,
        final_status,
        final_reason,
        final_reasx
    FROM CY
    QUALIFY ROW_NUMBER() OVER (PARTITION BY HASH_KEY ORDER BY Case when final_status = 'Do Nothing --> Zone is Not Configured' then 1 
                                                                   when final_status = 'Do Nothing --> Customer is Not Residential' then 2 
                                                                   when final_status = 'Do Nothing --> Customer is Not Active and Residential' then 3 
                                                                   when final_status = 'Do Nothing --> No service History exists' then 4
                                                                   when final_status = 'Do Nothing--> No service codes to update' then 5 
                                                                   when final_status = 'Do Nothing --> Not Eligible for Delete' then 6
                                                                   when final_status = 'Do Nothing --> Not Eligible for Insert' then 7 
                                                                   when final_status = 'Do Nothing --> Not Eligible for Update' then 8
                                                                   ELSE 9 END  
                              ) = 1

) a
--QUALIFY row_number() over(partition by hash_key,wml_id order by hash_key)=1
) a




