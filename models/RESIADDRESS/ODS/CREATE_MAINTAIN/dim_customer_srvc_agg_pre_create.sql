{{
    config(
        materialized='table',
        pre_hook = " drop table if exists {{ source('resiaddress_ods', 'dim_customer_srvc_agg') }} ",
        post_hook = " alter table {{ this }} rename to {{ source('resiaddress_ods', 'dim_customer_srvc_agg') }}"
    )
}}

with presentation_resiaddress_dim_customer_mas_srvc_msw_vw as 
(   
    select * from {{ ref('dim_customer_mas_srvc_msw_pre_create_table') }}
),

presentation_resiaddress_dim_customer_mas_srvc_ssry_vw as 
(
    select * from {{ ref('dim_customer_mas_srvc_ssry_pre_create_table') }}
),

presentation_resiaddress_dim_customer_mas_srvc_ywas_vw as 
(
    select * from {{ ref('dim_customer_mas_srvc_ywas_pre_create_table') }}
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
         cntrOwnBy,
         SEQUENCE_NUMBER
from presentation_resiaddress_dim_customer_mas_srvc_msw_vw s
  --below where clause allows bulk default route records to flow if bulk service not present in either of SSRY/YWAS view
  where WASTELEVELCATEGORY = 'MSW'
  or (WASTELEVELCATEGORY IN ('BULK','YWST') and route_num <> '?888')
  or(
		WASTELEVELCATEGORY = 'BULK' and route_num = '?888'
		and NOT EXISTS
            (
                select 1 from presentation_resiaddress_dim_customer_mas_srvc_ssry_vw vw1 where vw1.wml_id = s.wml_id and vw1.WASTELEVELCATEGORY ='BULK'
				UNION
				select 1 from presentation_resiaddress_dim_customer_mas_srvc_ywas_vw vw2 where vw2.wml_id = s.wml_id and vw2.WASTELEVELCATEGORY ='BULK'
            )
	)
	or(
		WASTELEVELCATEGORY = 'YWST' and route_num = '?888'
		and NOT EXISTS
            (
                select 1 from presentation_resiaddress_dim_customer_mas_srvc_ssry_vw vw1 where vw1.wml_id = s.wml_id and vw1.WASTELEVELCATEGORY ='YWST'
				UNION
				select 1 from presentation_resiaddress_dim_customer_mas_srvc_ywas_vw vw2 where vw2.wml_id = s.wml_id and vw2.WASTELEVELCATEGORY ='YWST'
            )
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
         cntrOwnBy,
         SEQUENCE_NUMBER
from presentation_resiaddress_dim_customer_mas_srvc_ssry_vw s
  where WASTELEVELCATEGORY = 'SSRY'
  or(  WASTELEVELCATEGORY = 'BULK' 
		and NOT EXISTS
		(
			select 1 from presentation_resiaddress_dim_customer_mas_srvc_msw_vw vw1 where vw1.wml_id = s.wml_id and vw1.WASTELEVELCATEGORY ='BULK'
			and vw1.route_num <> '?888'
		)
	)
	 or(  WASTELEVELCATEGORY = 'YWST' 
		and NOT EXISTS
		(
			select 1 from presentation_resiaddress_dim_customer_mas_srvc_msw_vw vw1 where vw1.wml_id = s.wml_id and vw1.WASTELEVELCATEGORY ='YWST'
			and vw1.route_num <> '?888'
		)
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
         cntrOwnBy,
         SEQUENCE_NUMBER
 from presentation_resiaddress_dim_customer_mas_srvc_ywas_vw s
  where WASTELEVELCATEGORY = 'YWAS'
  or(  WASTELEVELCATEGORY = 'BULK' 
		and NOT EXISTS
		(
			select 1 from presentation_resiaddress_dim_customer_mas_srvc_msw_vw vw1 where vw1.wml_id = s.wml_id and vw1.WASTELEVELCATEGORY ='BULK'
			and vw1.route_num <> '?888'
			union
			select 1 from presentation_resiaddress_dim_customer_mas_srvc_ssry_vw vw2 where vw2.wml_id = s.wml_id and vw2.WASTELEVELCATEGORY ='BULK'
			and vw2.route_num <> '?888'
		)
	)
	or(  WASTELEVELCATEGORY = 'YWST' 
		and NOT EXISTS
		(
			select 1 from presentation_resiaddress_dim_customer_mas_srvc_msw_vw vw1 where vw1.wml_id = s.wml_id and vw1.WASTELEVELCATEGORY ='YWST'
			and vw1.route_num <> '?888'
			union
			select 1 from presentation_resiaddress_dim_customer_mas_srvc_ssry_vw vw2 where vw2.wml_id = s.wml_id and vw2.WASTELEVELCATEGORY ='YWST'
			and vw2.route_num <> '?888'
		)
	)
)
, 
summary_candidate as (
select distinct a.zone_id, 
                a.wml_id, 
                count(distinct wastelevelcategory) wl 
    from candidate_services a
group by a.zone_id, a.wml_id
)
select distinct cs.* 
from candidate_services cs 
join summary_candidate sc on sc.wml_id = cs.wml_id and sc.zone_id = cs.zone_id
join route_config rc on cs.zone_id = rc.zone_id and rc.active_flg = 'Y'
where sc.wl = rc.mt
order by wml_id