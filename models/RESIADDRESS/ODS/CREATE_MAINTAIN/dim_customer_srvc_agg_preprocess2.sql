{{
    config(
        materialized='table'
    )
}}

with resiaddress_ods_dim_customer_srvc_agg_preprocess1 as 
(
    select * from {{ ref('dim_customer_srvc_agg_preprocess1') }}
)

select service_query.zone_id
     , service_query.wml_id
     , service_query.lat
     , service_query.lon
     , service_query.hauling_site
     , service_query.route_num
     , service_query.dy
     , service_query.waste_type_descr
     , service_query.pda_type_desc
     , rank() over (partition by zone_id, wml_id, waste_type_descr, hauling_site, id order by id) as cntRank
     , id
 from resiaddress_ods_dim_customer_srvc_agg_preprocess1 as service_query