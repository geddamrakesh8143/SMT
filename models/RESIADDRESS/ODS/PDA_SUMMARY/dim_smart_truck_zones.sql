
{{
    config(
        materialized='table'
    )
}}

with resiaddress_ods_fct_aev3_st_all_cust_agg as  (
        
        select * from {{ ref('fct_aev3_st_all_cust_agg_postprocess') }}

),

resiaddress_ods_fct_aev3_st_serviced_cust_agg as  (
        
        select * from {{ ref('fct_aev3_st_serviced_cust_agg') }}

)

Select  DISTINCT ZONE_ID, 
        ST_CNT/Tot_cnt >= .2 as SMART_TUCK_ZONE
from 
(
select count_if(st.dim_address_key is not null) as ST_CNT, count(a.ZONE_ID) as Tot_CNT, a.ZONE_ID 
  from (
        select distinct a.dim_address_key,a.zone_id 
        from 
            (
                select dim_address_key,zone_id from resiaddress_ods_fct_aev3_st_all_cust_agg where IFNULL(ADDRESS_NUMBER,'') <> '' 
            ) a 
       ) a 
  left join (
                select distinct b.dim_address_key 
                from 
                    (
                        select distinct dim_address_key from resiaddress_ods_fct_aev3_st_serviced_cust_agg
                    ) b
            ) st on st.dim_address_key = a.dim_address_key
  group by a.zone_id
  order by st_cnt asc
)