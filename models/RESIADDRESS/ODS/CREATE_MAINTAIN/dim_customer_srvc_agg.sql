{{
    config(
        materialized='table'
    )
}}

with presentation_resiaddress_dim_customer_mas_srvc_msw_vw as 
(
    select * from {{ source('presentation_resiaddress', 'dim_customer_mas_srvc_msw_vw') }}
),

presentation_resiaddress_dim_customer_mas_srvc_ssry_vw as 
(
    select * from {{ source('presentation_resiaddress', 'dim_customer_mas_srvc_ssry_vw') }}
),

presentation_resiaddress_dim_customer_mas_srvc_ywas_vw as 
(
    select * from {{ source('presentation_resiaddress', 'dim_customer_mas_srvc_ywas_vw') }}
),

reference_ods_dim_customer_route_config as 
(
    select * from {{ source('reference_ods', 'dim_customer_route_config') }}
),

reference_ods_dim_customer_mas_config as 
(
    select * from {{ source('presentation_resiaddress', 'dim_customer_mas_config_vw') }}
),

route_config as (
select c.zone_id, 
       active_flg,
       count(distinct material_type) mt
  from reference_ods_dim_customer_mas_config c 
  join reference_ods_dim_customer_route_config rc on c.zone_id = rc.zone_id 
  where status_cd = 'A' 
  group by c.zone_id,active_flg
), 

candidate_services as (
select ZONE_ID,
         WML_ID,
         SERVICEQTY,
         MASSERVICECODE,
         WASTELEVELCATEGORY,
         ROUTE_NUM,
         SERVICEDAY,
         CNTRANK,
         ROUTE_GROUP_NUM,
         ROUT_GROUP_NUM_AGG,
         OCCURS,
         cntrOwnBy
  from presentation_resiaddress_dim_customer_mas_srvc_msw_vw
  UNION
  select ZONE_ID,
         WML_ID,
         SERVICEQTY,
         MASSERVICECODE,
         WASTELEVELCATEGORY,
         ROUTE_NUM,
         SERVICEDAY,
         CNTRANK,
         ROUTE_GROUP_NUM,
         ROUT_GROUP_NUM_AGG,
         OCCURS,
         cntrOwnBy
  from presentation_resiaddress_dim_customer_mas_srvc_ssry_vw s
  where NOT EXISTS (
                      select 1
                      from reference_ods_dim_customer_route_config c
                      where c.material_type = 'MSW' and s.route_group_num = c.route_group_num and s.zone_id = c.zone_id
  )
  UNION
  select ZONE_ID,
         WML_ID,
         SERVICEQTY,
         MASSERVICECODE,
         WASTELEVELCATEGORY,
         ROUTE_NUM,
         SERVICEDAY,
         CNTRANK,
         ROUTE_GROUP_NUM,
         ROUT_GROUP_NUM_AGG,
         OCCURS,
         cntrOwnBy
  from presentation_resiaddress_dim_customer_mas_srvc_ywas_vw s
  where NOT EXISTS (
                      select 1
                      from reference_ods_dim_customer_route_config c
                      where c.material_type IN ('MSW','SSRY') and s.route_group_num = c.route_group_num and s.zone_id = c.zone_id
                  )
), 
summary_candidate as (
select distinct a.zone_id, 
                a.wml_id, 
                count(distinct wastelevelcategory) wl 
    from candidate_services a
group by a.zone_id, a.wml_id
)
select distinct cs.* ,NULL AS SEQUENCE_NUMBER 
from candidate_services cs 
join summary_candidate sc on sc.wml_id = cs.wml_id and sc.zone_id = cs.zone_id
join route_config rc on cs.zone_id = rc.zone_id and rc.active_flg = 'Y'
---where sc.wl = rc.mt