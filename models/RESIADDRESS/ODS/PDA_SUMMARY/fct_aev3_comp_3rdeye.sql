{{
    config(
        materialized='table'
    )
}}

with resiaddress_ods_address_master_cleansed as (

    select * from {{ source('resiaddress_ods', 'address_master_cleansed') }}
  
),

datamart_generic_dim_haul_site_route as (

    select * from {{ source('datamart_generic', 'dim_haul_site_route') }}
),

reference_ods_st_sublob_material_config as (

    select * from {{ source('reference_ods', 'st_sublob_material_config') }}
),

resiaddress_fct_customer_identification as (

    select cu.* from {{ source('resiaddress_ods', 'fct_customer_identification') }}  cu 
    join datamart_generic_dim_haul_site_route hsr on cu.ROUTE_ID = hsr.route_num and cu.site_cd = hsr.dim_org_site_key
    left join reference_ods_st_sublob_material_config lob on hsr.dim_collect_sub_lob_key = lob.sub_lob_cd
    where lob.lob_name = 'RESIDENTIAL'
),

resiaddress_ods_parcel_zone as (

    select * from {{ ref('ODS_PARCEL_ZONE') }}
  
),

resicontract_ods_geo_zone as (

    select * from {{ ref('ODS_GEO_ZONE') }}
  
),

resiaddress_ods_dim_cust_account_agg_x as (

    select * from {{ ref('dim_cust_account_agg_x') }}
),

x3rdeye_ods_events as (

    select * from {{ source('3rdeye_ods', 'events') }}
),

x3rdeye_ods_events_media as (

    select * from {{ source('3rdeye_ods', 'events_media') }}
),

event_data as (

                select e.eventid, e.ocs_route_id, e.driver_id, e.vendor_media_page, e.vehicle_no, media_url, camera_position, content_type as psv_content_type, content_type as property_content_type
                from x3rdeye_ods_events e left join (select * from x3rdeye_ods_events_media where lower(ltrim(rtrim(content_type))) = 'image/jpeg') em on e.eventid = em.eventid
                where event_date >= current_date() - 65
), 

cont_type_pivot as (
                    select  eventid, ocs_route_id, driver_id, vendor_media_page, vehicle_no, psv_content_type, property_content_type, "'PSV'" as PSV_MEDIAL_URL, "'Property'" as PROPERTY_MEDIA_URL
                    from event_data
                    pivot (max(media_url) for camera_position in ('PSV', 'Property')) as ev
),

resiaddress_ods_fct_cust_account_services as (

    select * from {{ ref('fct_cust_account_services_x') }}
)

select distinct cus1.wml_id
                ,cus1.MATERIAL_CATEGORY
                ,amc.standard_address
            ,amc.address_number
            ,amc.street_name_pre_directional
            ,amc.street_name
            ,amc.street_name_post_type
            ,amc.occupancy_type
            ,amc.occupancy_identifier
            ,amc.place_name
            ,amc.state_name
            ,amc.zip_code
            ,amc.summary
            ,amc.residential_delivery_cd
            ,amc.delivery_point_validation_cd
            ,amc.usps_active
            ,cus1.zone_typ
            ,cus1.lob
            ,cus1.zone_type_ind
            ,cus1.zone_id
            ,cus1.hauling_site
            ,zone_layer_name 
            ,service_date
            ,service_lat
            ,service_lon 
            ,CONFIDENCE_FLG
            ,arm_lift_datetime
            ,event_id 
            ,customer_unique_no
            ,ctp.ocs_route_id
            ,ctp.driver_id
            ,ctp.vendor_media_page
            ,ctp.vehicle_no
            ,ctp.psv_content_type
            ,ctp.property_content_type
            ,ctp.PSV_MEDIAL_URL
            ,ctp.PROPERTY_MEDIA_URL
            ,ocs_material
            ,amc.DIM_ADDRESS_KEY
            ,amc.DIM_BASE_ADDR_KEY
FROM
(          
select 
        DISTINCT      
                cus.wml_id
                ,case when zone_layer_name = 'FRANCHISE' THEN Null else cus.material_category end material_category
                ,gz.zone_typ
                ,gz.lob
                ,gz.zone_type_ind
                ,pz.zone_id
                ,CASE WHEN pz.zone_layer_name IN ('SOS_OMR','PRICING_OMR','SOS_OTHER') THEN 'OPEN MARKET'
                        ELSE pz.zone_layer_name END as zone_layer_name 
                --,max(cus.route_execution_date) as service_date
                --,median(cus.service_lat) as service_lat
                --,median(cus.service_lon) as service_lon 
                ,cus.route_execution_date as service_date
                ,cus.service_lat as service_lat
                ,cus.service_lon as service_lon
                ,CONFIDENCE_FLG
                ,arm_lift_datetime
                ,event_id 
                ,customer_unique_no
                ,ocs_material
                ,hauling_site
                 
FROM
(
    select distinct  service_lat
                    ,service_lon
                    ,wml_id
                    ,hauling_site
                    ,route_num
                    ,route_order_key
                    ,route_execution_date
                    ,material_category
                    ,ocs_material
                    ,CONFIDENCE_FLG
                    ,arm_lift_datetime
                    ,event_id 
                    ,customer_unique_no
    FROM (
            --logic changes to support PDA logic usage
            SELECT   service_lat
                    ,service_lon
                    ,wml_id
                    ,hauling_site
                    ,route_num
                    ,route_order_key
                    ,route_execution_date
                    ,material_category
                    ,ocs_material
                    ,CONFIDENCE_FLG
                    ,arm_lift_datetime
                    ,event_id 
                    ,customer_unique_no 
            FROM 
                (
                select distinct 
                                cus.service_lat
                                ,cus.service_lon      
                                ,cus.wml_id
                                ,cus.site_cd as  hauling_site
                                ,cus.route_id as route_num
                                ,cus.route_key as route_order_key
                                ,cus.route_date as route_execution_date
                                ,CASE WHEN cus.material_category = 'MSW' THEN 14
                                    WHEN cus.material_category IN ('ORGANIC') THEN 15
                                    WHEN cus.material_category IN ('RECYCLABLE') THEN 16
                                    WHEN cus.material_category IN ('ORGANIC YARD WASTE','YARD WASTE ORGANIC') THEN 17
                                ELSE 20 END material_category
                                ,cus.material_category as ocs_material
                                ,CASE WHEN CONFIDENCE_LEVEL >= 90 THEN 'High' ELSE 'Low' END as CONFIDENCE_FLG
                                ,cus.arm_lift_datetime
                                ,cus.event_id 
                                /*,CASE WHEN CASE WHEN cus.SERVICE_PARCEL_ZONE IN ('PRICING_OMR','SOS_OTHER','SOS_OMR') THEN 'OPEN MARKET' ELSE cus.SERVICE_PARCEL_ZONE END = dx.PARCEL_ZONE
                                            THEN CASE WHEN cus.SERVICE_PARCEL_ZONE = 'FRANCHISE' THEN dx.LAST_MAS_NO 
                                                    WHEN cus.SERVICE_PARCEL_ZONE IN ('PRICING_OMR','SOS_OTHER','SOS_OMR') 
                                                    THEN CASE WHEN cus.material_category = dx.waste_type_desc 
                                                                THEN dx.LAST_MAS_NO
                                                        ELSE 0 END
                                                ELSE 0 END
                                ELSE '0' END AS CUSTOMER_UNIQUE_NO */
                                ,CASE WHEN dx.PARCEL_ZONE = 'FRANCHISE' THEN dx.LAST_MAS_NO 
                                     WHEN dx.PARCEL_ZONE IN ('PRICING_OMR','SOS_OTHER','SOS_OMR','OPEN MARKET') 
                                 THEN CASE WHEN cus.material_category = dx.waste_type_desc 
                                          THEN dx.LAST_MAS_NO ELSE 0 END
                                 ELSE 0 END AS CUSTOMER_UNIQUE_NO
                    from resiaddress_fct_customer_identification cus
                       left join (
                                select a.*,b.waste_type_desc from resiaddress_ods_dim_cust_account_agg_x a
                                join resiaddress_ods_fct_cust_account_services b
                                on a.wml_id = b.wml_id and a.last_mas_no = b.customer_unique_no 
                                where b.waste_type_desc <> '' 
                            ) dx
                        ON dx.wml_id = cus.wml_id
                        where cus.event_id <> '0' 
                        and cus.route_date >= current_date() - 60 
                        qualify row_number() over(partition by cus.event_id order by CUSTOMER_UNIQUE_NO desc)=1
            ) x --WHERE  CUSTOMER_UNIQUE_NO <> '0'  
    UNION ALL
    select distinct 
                 cus.latitude as service_lat
                ,cus.longitude as service_lon
                ,xref.wml_id as wml_id
                ,cus.vehicle_site as hauling_site
                ,cus.route_id as route_num
                ,cus.schedule_id as route_order_key
                ,cus.event_date as route_execution_date
                ,CASE WHEN coalesce(cus.material_category, cus.ocs_route_material,cus.customer_material_category) = 'MSW' THEN 14
                      WHEN coalesce(cus.material_category, cus.ocs_route_material,cus.customer_material_category) IN ('ORGANIC') THEN 15
                      WHEN coalesce(cus.material_category, cus.ocs_route_material,cus.customer_material_category) IN ('RECYCLABLE') THEN 16
                      WHEN coalesce(cus.material_category, cus.ocs_route_material,cus.customer_material_category) IN ('ORGANIC YARD WASTE','YARD WASTE ORGANIC') THEN 17
                 ELSE 20 END material_category
                ,coalesce(cus.material_category, cus.ocs_route_material,cus.customer_material_category) as ocs_material
                ,'High' as CONFIDENCE_FLG
                ,cus.arm_lift_datetime
                ,cus.eventid as event_id
                ,cus.customer_unique_id as customer_unique_no
    from x3rdeye_ods_events cus 
    JOIN resiaddress_ods_dim_cust_account_agg_x xref 
    on xref.last_mas_no = cus.customer_unique_id
    JOIN resiaddress_ods_address_master_cleansed amc
    on amc.source_id = xref.wml_id and amc.source = 'MELISSA'
    where event_date >= current_date() - 60 --and cus.vehicle_site in (select distinct sitenumber from resiaddress_ods_srm_enabled_sites)
    --qualify row_number() over(partition by xref.wml_id,cus.vehicle_site,cus.schedule_id,cus.route_id order by cus.event_date desc) = 1
    )  --qualify row_number() over(partition by wml_id,material_category order by route_execution_date desc) = 1
) cus
  join resiaddress_ods_parcel_zone pz
      on pz.wml_id = cus.wml_id
  left join resicontract_ods_geo_zone gz
      on gz.zone_id = pz.zone_id AND CASE WHEN gz.LOB in (14,15,16,17) and cus.MATERIAL_CATEGORY in (14,15,16,17) THEN gz.LOB = cus.MATERIAL_CATEGORY ELSE 1=1 END
            /* group by cus.wml_id
                ,cus.material_category
                ,gz.zone_typ
                ,gz.lob
                ,gz.zone_type_ind
                ,pz.zone_id
                ,pz.zone_layer_name
                ,CONFIDENCE_FLG */
) cus1 join resiaddress_ods_address_master_cleansed amc
      on amc.source_id = cus1.wml_id
       left join cont_type_pivot ctp 
      on ctp.eventid = event_id
--Qualify ROW_NUMBER() over(partition by cus1.wml_id,MATERIAL_CATEGORY,zone_id,zone_layer_name ORDER BY cus1.wml_id)=1




