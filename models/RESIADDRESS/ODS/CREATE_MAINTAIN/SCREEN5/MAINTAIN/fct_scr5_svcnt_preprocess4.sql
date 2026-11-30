{{
    config(
        materialized='table'
    )
}}

with resiaddress_ods_fct_scr5_mas_routes_preprocess3 as 
(
    select * from {{ ref('fct_scr5_mas_routes_preprocess3') }}
)

select customer_unique_no, 
	   masservicecode, 
       DAY_OF_WEEK,
       svcCnt,
       case when ifnull(svcCnt,0) > 1 then 'Service Count is Greater than 1' else 'Service Count is equal to or less than 1' end as Reason6
from 
(
    select customer_unique_no, 
        masservicecode, 
        DAY_OF_WEEK,
        max(SRVC_DAY_SEQ) as svcCnt
    from (
            select distinct customer_unique_no
                            ,WASTELEVELCATEGORY
                            ,svcode as MASSERVICECODE
                            ,DAY_OF_WEEK
                            ,SRVC_DAY_SEQ
            from resiaddress_ods_fct_scr5_mas_routes_preprocess3 where Reason2 in ('Zone is Configured') 
            )
    group by customer_unique_no, masservicecode,DAY_OF_WEEK
)