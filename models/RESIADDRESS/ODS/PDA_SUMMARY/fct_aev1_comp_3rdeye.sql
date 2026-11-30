/* This table will have all non st events for last 60 days*/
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


resiaddress_ods_customer as (

    select cu.* from {{ ref('ODS_RESI_CUSTOMER') }} cu 
    join datamart_generic_dim_haul_site_route hsr on cu.route_num = hsr.route_num and cu.hauling_site = hsr.dim_org_site_key
    left join reference_ods_st_sublob_material_config lob on hsr.dim_collect_sub_lob_key = lob.sub_lob_cd
    where lob.lob_name = 'RESIDENTIAL' and cu.ndx is null 
  
),

resiaddress_ods_parcel_zone as (

    select * from {{ ref('ODS_PARCEL_ZONE') }}
  
),

resicontract_ods_geo_zone as (

    select * from {{ ref('ODS_GEO_ZONE') }}
  
),

resiaddress_ods_fct_route_events_qaterly as (

    select * from {{ ref('fct_route_events_qaterly') }}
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
            ,zone_layer_name 
            ,service_date
            ,service_lat
            ,service_lon 
            ,amc.DIM_ADDRESS_KEY
            ,amc.DIM_BASE_ADDR_KEY
FROM
(          
select 
        DISTINCT      
                cus.wml_id
                ,case when zone_layer_name = 'FRANCHISE' THEN Null else fre.MATERIAL_CATEGORY end MATERIAL_CATEGORY
                ,gz.zone_typ
                ,gz.lob
                ,gz.zone_type_ind
                ,pz.zone_id
                ,CASE WHEN pz.zone_layer_name IN ('SOS_OMR','PRICING_OMR','SOS_OTHER') THEN 'OPEN MARKET'
                        ELSE pz.zone_layer_name END as zone_layer_name 
                ,max(cus.route_execution_date) as service_date
                ,median(cus.service_lat) as service_lat
                ,median(cus.service_lon) as service_lon 
                 
FROM
(

    select distinct 
                 cus.service_lat
                ,cus.service_lon      
                ,cus.wml_id
                ,cus.hauling_site
                ,cus.route_num
                ,cus.route_order_key
                ,cus.route_execution_date
    from resiaddress_ods_customer cus 
    where cus.ndx is null 
        and cus.service_lat is not null 
        and cus.service_lon is not null 
        and cus.route_execution_date >= current_date() - 60
    Qualify ROW_NUMBER() over(partition by wml_id, hauling_site,route_order_key,route_num order by route_execution_date desc) = 1
) cus
  join 
        (
            select distinct CASE WHEN TRIM(fre.MATERIAL_CATEGORY) = 'MSW' THEN 14
                      WHEN TRIM(fre.MATERIAL_CATEGORY) IN ('ORGANIC') THEN 15
                      WHEN TRIM(fre.MATERIAL_CATEGORY) IN ('RECYCLABLE') THEN 16
                      WHEN TRIM(fre.MATERIAL_CATEGORY) IN ('ORGANIC YARD WASTE','YARD WASTE ORGANIC') THEN 17
                 ELSE 20 END MATERIAL_CATEGORY
                 ,fre.service_date
                 ,fre.route_num
                 ,fre.dim_org_site_key
                 ,fre.dim_route_exec_status_key
            from resiaddress_ods_fct_route_events_qaterly fre 
            where fre.LOB_NAME = 'RESIDENTIAL'
        ) fre
    ON fre.service_date = to_date(cus.route_execution_date)
            AND fre.route_num = cus.route_num
            AND cus.hauling_site = fre.dim_org_site_key
            AND cus.route_order_key = fre.dim_route_exec_status_key
  join resiaddress_ods_parcel_zone pz
      on pz.wml_id = cus.wml_id
  join resicontract_ods_geo_zone gz
      on gz.zone_id = pz.zone_id AND CASE WHEN gz.LOB in (14,15,16,17) and fre.MATERIAL_CATEGORY in (14,15,16,17) THEN gz.LOB = fre.MATERIAL_CATEGORY ELSE 1=1 END
            group by cus.wml_id
                ,fre.MATERIAL_CATEGORY
                ,gz.zone_typ
                ,gz.lob
                ,gz.zone_type_ind
                ,pz.zone_id
                ,pz.zone_layer_name
) cus1 join resiaddress_ods_address_master_cleansed amc
      on amc.source_id = cus1.wml_id
Qualify ROW_NUMBER() over(partition by cus1.wml_id,MATERIAL_CATEGORY,zone_id,zone_layer_name,amc.place_name ORDER BY cus1.wml_id)=1 --> added place_name to get distinct cities