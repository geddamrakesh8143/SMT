{{
    config(
        materialized='table'
    )
}}

with resiaddress_ods_fct_scr5_mas_routes_preprocess3 as 
(
    select * from {{ ref('fct_scr5_mas_routes_preprocess3') }}
)


select customer_unique_no, material_type,
      array_agg(distinct svcode) WITHIN GROUP ( order by svcode) as serv_arr
from resiaddress_ods_fct_scr5_mas_routes_preprocess3 where Reason2 in ('Zone is Configured') 
group by customer_unique_no,material_type


