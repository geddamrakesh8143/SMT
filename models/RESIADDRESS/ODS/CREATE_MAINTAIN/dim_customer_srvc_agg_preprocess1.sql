{{
    config(
        materialized='table'
    )
}}

with presentation_resiaddress_dim_customer_mas_vw as 
(
    select * from {{ source('presentation_resiaddress', 'dim_customer_mas_vw') }}
    where zone_id in (
                        select distinct zone_id from {{ source('presentation_resiaddress', 'dim_customer_mas_config_vw') }}
                        where mas_master_bill_cmpny_cd is null and mas_master_bill_cust_num is null
                     )
),
/*
resiaddress_ods_customer as 
(
    select * from {{ source('resiaddress_ods', 'customer') }} 
        where route_execution_date > dateadd(month, -6,current_date()) 
        and service_lat is not null
        and ndx is null 
),
*/
datamart_generic_dim_haul_site_route as 
(
    select * from {{ source('datamart_generic', 'dim_haul_site_route') }}
),

reference_ods_st_sublob_material_config as 
(
    select * from {{ source('reference_ods', 'st_sublob_material_config') }}
),

corelogic_ods_corelogic as 
(
    select * from {{ source('corelogic_ods', 'corelogic') }}
),

resiaddress_ods_fct_customer_identification as 
(
    select * from {{ source('resiaddress_ods', 'fct_customer_identification') }} 
        where route_date >= current_date()-180 and event_id > 0
),

x3rdeye_ods_events as 
(
    select * from {{ source('3rdeye_ods', 'events') }} where event_date > dateadd(month, -6,current_date())
),

reference_ods_dim_customer_route_config as 
(
    select * from {{ source('reference_ods', 'dim_customer_route_config') }}
),

CTE_MSW AS
(
select a.zone_id
     , a.wml_id
     , a.lat
     , a.lon
     , a.hauling_site
     , a.route_num
     , a.dy
     ,a.waste_type_descr
     , a.pda_type_desc
     ,cnt 
     , row_number() over (partition by a.zone_id, a.wml_id, a.waste_type_descr order by cnt desc) as id 
from (
    select * from 
     (
    /* --> AEV1 data should not be used for without RFA
      select  a.zone_id
            , a.wml_id as wml_id
            , a.lat
            , a.lon
            , cu.hauling_site
            , cu.route_num
            , dayname(cu.ROUTE_EXECUTION_DATE) as dy
            , a.pda_type_desc
            ,case when lob.material_category is null THEN 'Unknown' ELSE 
                        decode(
                                lob.material_category,
                                'MSW', 'MSW', 
                                'RECYCLABLE', 'SSRY',
                                'ORGANIC', 'YWAS',
                                'YARD WASTE ORGANIC', 'YWAS',
                                'ORGANIC YARD WASTE', 'YWAS',
                                null, 'Unknown'
                              )  END as waste_type_descr
            ,count(*) as cnt
     from presentation_resiaddress_dim_customer_mas_vw a --cu.wml_id||'_'||MONTH(CURRENT_DATE)||DAY(CURRENT_DATE)||'_1'
           left join resiaddress_ods_customer cu on split_part(a.wml_id,'_',0) = cu.wml_id 
           left join datamart_generic_dim_haul_site_route hsr on cu.route_num = hsr.route_num and cu.hauling_site = hsr.dim_org_site_key
           left join reference_ods_st_sublob_material_config lob on hsr.dim_collect_sub_lob_key = lob.sub_lob_cd
           left join corelogic_ods_corelogic cl on cl.wml_id  =a.wml_id 
           where route_execution_date > dateadd(month, -2,current_date()) and lob.material_category = 'MSW'
           group by a.zone_id, a.wml_id, a.lat, a.lon, cu.hauling_site, cu.route_num, dy, waste_type_descr, a.pda_type_desc
    UNION ALL
    */
     select cmv.zone_id
          , sts.wml_id  as wml_id
          , cmv.lat
          , cmv.lon
          , e.customer_site as hauling_site
          , e.ocs_route_id as route_num
          , dayname(e.event_date) as dy
          , cmv.pda_type_desc
          , case when sts.material_category is null THEN 'Unknown' ELSE 
                        decode(
                                sts.material_category,
                               'MSW', 'MSW', 
                               'RECYCLABLE', 'SSRY',
                               'ORGANIC', 'YWAS',
                               'YARD WASTE ORGANIC', 'YWAS',
                               'ORGANIC YARD WASTE', 'YWAS',
                               null, 'Unknown'
                               ) 
          END as waste_type_descr
          , count(*) as cnt 
     from presentation_resiaddress_dim_customer_mas_vw cmv 
        left join resiaddress_ods_fct_customer_identification sts on split_part(cmv.wml_id,'_',0) = sts.wml_id  and  sts.route_date > dateadd(month, -2,current_date())
        left join x3rdeye_ods_events e on sts.event_id = e.eventid  and e.event_date > dateadd(month, -2,current_date())
        left join reference_ods_dim_customer_route_config rc on sts.route_id = rc.route_num
        where sts.material_category = 'MSW'
    group by cmv.zone_id, sts.wml_id, cmv.lat, cmv.lon, e.customer_site, e.ocs_route_id, dy, waste_type_descr, cmv.pda_type_desc 
    ) as a
    QUALIFY ROW_NUMBER() OVER(partition by  wml_id, zone_id, lat, lon, hauling_site, route_num, dy, waste_type_descr, pda_type_desc order by wml_id)=1
    ) a 
    group by a.zone_id, a.wml_id, a.lat, a.lon, a.hauling_site, a.route_num, a.dy, a.waste_type_descr, a.pda_type_desc, cnt
),

CTE_SSRY as 
(
select a.zone_id
     , a.wml_id
     , a.lat
     , a.lon
     , a.hauling_site
     , a.route_num
     , a.dy
     ,a.waste_type_descr
     , a.pda_type_desc
     ,cnt 
     , row_number() over (partition by a.zone_id, a.wml_id, a.waste_type_descr order by cnt desc) as id 
from (
    select * from 
     (
      /*
      select  a.zone_id
            , a.wml_id as wml_id
            , a.lat
            , a.lon
            , cu.hauling_site
            , cu.route_num
            , dayname(cu.ROUTE_EXECUTION_DATE) as dy
            , a.pda_type_desc
            ,case when lob.material_category is null THEN 'Unknown' ELSE 
                        decode(
                                lob.material_category,
                                'MSW', 'MSW', 
                                'RECYCLABLE', 'SSRY',
                                'ORGANIC', 'YWAS',
                                'YARD WASTE ORGANIC', 'YWAS',
                                'ORGANIC YARD WASTE', 'YWAS',
                                null, 'Unknown'
                              )  END as waste_type_descr
            ,count(*) as cnt
     from presentation_resiaddress_dim_customer_mas_vw a --cu.wml_id||'_'||MONTH(CURRENT_DATE)||DAY(CURRENT_DATE)||'_1'
           left join resiaddress_ods_customer cu on split_part(a.wml_id,'_',0) = cu.wml_id 
           left join datamart_generic_dim_haul_site_route hsr on cu.route_num = hsr.route_num and cu.hauling_site = hsr.dim_org_site_key
           left join reference_ods_st_sublob_material_config lob on hsr.dim_collect_sub_lob_key = lob.sub_lob_cd
           left join corelogic_ods_corelogic cl on cl.wml_id  =a.wml_id 
           where route_execution_date > dateadd(month, -3,current_date()) and lob.material_category = 'RECYCLABLE'
           group by a.zone_id, a.wml_id, a.lat, a.lon, cu.hauling_site, cu.route_num, dy, waste_type_descr, a.pda_type_desc
    UNION ALL
    */
     select cmv.zone_id
          , sts.wml_id  as wml_id
          , cmv.lat
          , cmv.lon
          , e.customer_site as hauling_site
          , e.ocs_route_id as route_num
          , dayname(e.event_date) as dy
          , cmv.pda_type_desc
          , case when sts.material_category is null THEN 'Unknown' ELSE 
                        decode(
                                sts.material_category,
                               'MSW', 'MSW', 
                               'RECYCLABLE', 'SSRY',
                               'ORGANIC', 'YWAS',
                               'YARD WASTE ORGANIC', 'YWAS',
                               'ORGANIC YARD WASTE', 'YWAS',
                               null, 'Unknown'
                               ) 
          END as waste_type_descr
          , count(*) as cnt 
     from presentation_resiaddress_dim_customer_mas_vw cmv 
        left join resiaddress_ods_fct_customer_identification sts on split_part(cmv.wml_id,'_',0) = sts.wml_id  and  sts.route_date > dateadd(month, -3,current_date())
        left join x3rdeye_ods_events e on sts.event_id = e.eventid  and e.event_date > dateadd(month, -3,current_date())
        left join reference_ods_dim_customer_route_config rc on sts.route_id = rc.route_num
        where sts.material_category = 'RECYCLABLE'
    group by cmv.zone_id, sts.wml_id, cmv.lat, cmv.lon, e.customer_site, e.ocs_route_id, dy, waste_type_descr, cmv.pda_type_desc 
    ) as a
    QUALIFY ROW_NUMBER() OVER(partition by  wml_id, zone_id, lat, lon, hauling_site, route_num, dy, waste_type_descr, pda_type_desc order by wml_id)=1
    ) a 
    group by a.zone_id, a.wml_id, a.lat, a.lon, a.hauling_site, a.route_num, a.dy, a.waste_type_descr, a.pda_type_desc, cnt
),

CTE_YWAS as 
(
select a.zone_id
     , a.wml_id
     , a.lat
     , a.lon
     , a.hauling_site
     , a.route_num
     , a.dy
     ,a.waste_type_descr
     , a.pda_type_desc
     ,cnt 
     , row_number() over (partition by a.zone_id, a.wml_id, a.waste_type_descr order by cnt desc) as id 
from (
    select * from 
     (
      /*
      select  a.zone_id
            , a.wml_id as wml_id
            , a.lat
            , a.lon
            , cu.hauling_site
            , cu.route_num
            , dayname(cu.ROUTE_EXECUTION_DATE) as dy
            , a.pda_type_desc
            ,case when lob.material_category is null THEN 'Unknown' ELSE 
                        decode(
                                lob.material_category,
                                'MSW', 'MSW', 
                                'RECYCLABLE', 'SSRY',
                                'ORGANIC', 'YWAS',
                                'YARD WASTE ORGANIC', 'YWAS',
                                'ORGANIC YARD WASTE', 'YWAS',
                                null, 'Unknown'
                              )  END as waste_type_descr
            ,count(*) as cnt
     from presentation_resiaddress_dim_customer_mas_vw a --cu.wml_id||'_'||MONTH(CURRENT_DATE)||DAY(CURRENT_DATE)||'_1'
           left join resiaddress_ods_customer cu on split_part(a.wml_id,'_',0) = cu.wml_id 
           left join datamart_generic_dim_haul_site_route hsr on cu.route_num = hsr.route_num and cu.hauling_site = hsr.dim_org_site_key
           left join reference_ods_st_sublob_material_config lob on hsr.dim_collect_sub_lob_key = lob.sub_lob_cd
           left join corelogic_ods_corelogic cl on cl.wml_id  =a.wml_id 
           where route_execution_date > dateadd(month, -6,current_date()) and lob.material_category IN ('ORGANIC','YARD WASTE ORGANIC','ORGANIC YARD WASTE')
           group by a.zone_id, a.wml_id, a.lat, a.lon, cu.hauling_site, cu.route_num, dy, waste_type_descr, a.pda_type_desc
    UNION ALL
    */
     select cmv.zone_id
          , sts.wml_id  as wml_id
          , cmv.lat
          , cmv.lon
          , e.customer_site as hauling_site
          , e.ocs_route_id as route_num
          , dayname(e.event_date) as dy
          , cmv.pda_type_desc
          , case when sts.material_category is null THEN 'Unknown' ELSE 
                        decode(
                                sts.material_category,
                               'MSW', 'MSW', 
                               'RECYCLABLE', 'SSRY',
                               'ORGANIC', 'YWAS',
                               'YARD WASTE ORGANIC', 'YWAS',
                               'ORGANIC YARD WASTE', 'YWAS',
                               null, 'Unknown'
                               ) 
          END as waste_type_descr
          , count(*) as cnt 
     from presentation_resiaddress_dim_customer_mas_vw cmv 
        left join resiaddress_ods_fct_customer_identification sts on split_part(cmv.wml_id,'_',0) = sts.wml_id  and  sts.route_date > dateadd(month, -6,current_date())
        left join x3rdeye_ods_events e on sts.event_id = e.eventid  and e.event_date > dateadd(month, -6,current_date())
        left join reference_ods_dim_customer_route_config rc on sts.route_id = rc.route_num
        where sts.material_category IN ('ORGANIC','YARD WASTE ORGANIC','ORGANIC YARD WASTE')
    group by cmv.zone_id, sts.wml_id, cmv.lat, cmv.lon, e.customer_site, e.ocs_route_id, dy, waste_type_descr, cmv.pda_type_desc 
    ) as a
    QUALIFY ROW_NUMBER() OVER(partition by  wml_id, zone_id, lat, lon, hauling_site, route_num, dy, waste_type_descr, pda_type_desc order by wml_id)=1
    ) a 
    group by a.zone_id, a.wml_id, a.lat, a.lon, a.hauling_site, a.route_num, a.dy, a.waste_type_descr, a.pda_type_desc, cnt
)

select * from 
(

    select a.zone_id
         , a.wml_id
         , a.lat
         , a.lon
         , a.hauling_site
         , a.route_num
         , a.dy
         , a.waste_type_descr
         , a.pda_type_desc
         , a.cnt 
         , a.id  
    from CTE_MSW as a
    UNION ALL
    select a.zone_id
         , a.wml_id
         , a.lat
         , a.lon
         , a.hauling_site
         , a.route_num
         , a.dy
         , a.waste_type_descr
         , a.pda_type_desc
         , a.cnt 
         , a.id
    from CTE_SSRY as a
    UNION ALL
    select a.zone_id
         , a.wml_id
         , a.lat
         , a.lon
         , a.hauling_site
         , a.route_num
         , a.dy
         , a.waste_type_descr
         , a.pda_type_desc
         , a.cnt 
         , a.id
    from CTE_YWAS as a
) x