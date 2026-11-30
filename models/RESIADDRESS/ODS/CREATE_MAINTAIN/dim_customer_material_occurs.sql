{{
    config(
        materialized='table'
    )
}}

with reference_ods_dim_customer_route_config as 
(
    select * from {{ source('reference_ods', 'dim_customer_route_config') }}
),

resiaddress_ods_dim_customer_material_occurs_preprocess as 
(
    select * from {{ ref('dim_customer_material_occurs_preprocess') }}
),

presentation_resiaddress_dim_customer_mas_vw as 
(
    select * from {{ source('presentation_resiaddress', 'dim_customer_mas_vw') }}
    where zone_id in (select distinct zone_id from reference_ods_dim_customer_route_config where len(occurs)>1)
),

presentation_resiaddress_dim_customer_mas_srvc_vw as 
(
    select * from {{ source('presentation_resiaddress', 'dim_customer_mas_srvc_vw') }}
),

occurs_service as (
select c.zone_id
     , c.wml_id
     , s.wastelevelcategory as material_type
     , lat
     , lon
     , o.occurs
     , o.week_of_month
from presentation_resiaddress_dim_customer_mas_vw c
join presentation_resiaddress_dim_customer_mas_srvc_vw s 
    on c.wml_id = s.wml_id
left join resiaddress_ods_dim_customer_material_occurs_preprocess o 
    on s.wml_id = o.wml_id and s.wastelevelcategory = o.waste_type_descr
)

select x.zone_id
      ,x.wml_id
      ,case when x.material_type = 'SSRY' THEN 'RECYCLABLE'
            when x.material_type = 'MSW' THEN 'MSW'
            when x.material_type = 'YWAS' THEN 'YARD WASTE ORGANIC'
       else 'Unknown' end as WASTELEVELCATEGORY
      ,x.material_type as WASTE_TYPE_DESCR
      ,x.week_of_month as WEEK_OF_MONTH
      ,x.occurs
from 
(
select s.zone_id
     , s.wml_id
     , s.material_type
     , s.lat
     , s.lon
     , cn.occurs
     , cn.week_of_month
     , count(cn.occurs) as cnt
from occurs_service s
left join (
            select distinct zone_id
                          , wml_id
                          , lat
                          , lon
                          , occurs 
                          , week_of_month
            from occurs_service
          ) cn 
    on haversine(s.lat, s.lon, cn.lat, cn.lon)< .5 and s.wml_id <> cn.wml_id   and s.zone_id = cn.zone_id
    group by s.zone_id, s.wml_id, s.material_type, s.lat, s.lon, cn.occurs, cn.week_of_month
    QUALIFY row_number() OVER (PARTITION BY s.wml_id, s.material_type order by cnt desc) = 1
) x