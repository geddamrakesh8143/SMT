/* This table will have all non st events for last 60 days*/
{{
    config(
        materialized='table'
    )
}}

with resiaddress_ods_fct_aev3_comp_3rdeye as (

    select * from  {{ source('resiaddress_ods', 'fct_aev3_comp_3rdeye') }}
  
),

resiaddress_ods_fct_pda_summary_agg_v2 as (

    select * from {{ source('resiaddress_ods', 'fct_pda_summary_agg_v2') }}
)


SELECT  wml_id
            ,MATERIAL_CATEGORY
            ,standard_address
            ,address_number
            ,street_name_pre_directional
            ,street_name
            ,street_name_post_type
            ,occupancy_type
            ,occupancy_identifier
            ,place_name
            ,state_name
            ,zip_code
            ,summary
            ,residential_delivery_cd
            ,delivery_point_validation_cd
            ,usps_active
            ,zone_typ
            ,lob
            ,zone_type_ind
            ,zone_id
            ,zone_layer_name 
            ,service_date
            ,service_lat
            ,service_lon 
            ,CONFIDENCE_FLG
            ,arm_lift_datetime
            ,event_id 
            ,customer_unique_no
            ,ocs_route_id
            ,driver_id
            ,vendor_media_page
            ,vehicle_no
            ,psv_content_type
            ,property_content_type
            ,PSV_MEDIAL_URL
            ,PROPERTY_MEDIA_URL
            ,ocs_material
            ,DIM_ADDRESS_KEY
            ,DIM_BASE_ADDR_KEY
            ,ENGINE_PROCESSED
FROM
(
select       wml_id
            ,MATERIAL_CATEGORY
            ,standard_address
            ,address_number
            ,street_name_pre_directional
            ,street_name
            ,street_name_post_type
            ,occupancy_type
            ,occupancy_identifier
            ,place_name
            ,state_name
            ,zip_code
            ,summary
            ,residential_delivery_cd
            ,delivery_point_validation_cd
            ,usps_active
            ,zone_typ
            ,lob
            ,zone_type_ind
            ,zone_id
            --,hauling_site as site_cd
            ,zone_layer_name 
            ,service_date
            ,service_lat
            ,service_lon 
            ,CONFIDENCE_FLG
            ,arm_lift_datetime
            ,event_id 
            ,customer_unique_no
            ,ocs_route_id
            ,driver_id
            ,vendor_media_page
            ,vehicle_no
            ,psv_content_type
            ,property_content_type
            ,PSV_MEDIAL_URL
            ,PROPERTY_MEDIA_URL
            ,ocs_material
            ,DIM_ADDRESS_KEY
            ,DIM_BASE_ADDR_KEY
            ,'SSOT' AS ENGINE_PROCESSED
        FROM resiaddress_ods_fct_aev3_comp_3rdeye
UNION all
--Create an event entry for Suspects which are calculated based on nearest neighbor logic
select  a.wml_id
       ,b.material_category
       ,a.address as standard_address
       ,a.address_number
       ,a.street_name_pre_directional
       ,a.street_name
       ,a.occupancy_type
       ,a.occupancy_identifier
       ,a.city as place_name
       ,a.state_name
       ,a.zip_code
       ,b.summary
       ,b.residential_delivery_cd
       ,b.delivery_point_validation_cd
       ,b.usps_active
       ,b.zone_typ
       ,b.lob
       ,b.zone_type_ind
       ,a.zone_id
       ,a.zone_layer_name
       ,b.service_date
       ,b.service_lat
       ,b.service_lon
       ,b.confidence_flg
       ,b.arm_lift_datetime
       ,b.event_id
       ,b.customer_unique_no
       ,b.ocs_route_id
       ,b.driver_id
       ,b.vendor_media_page
       ,b.vehicle_no
       ,b.psv_content_type
       ,b.property_content_type
       ,b.psv_medial_url
       ,b.property_media_url
       ,b.ocs_material
       ,b.dim_address_key
       ,b.dim_base_addr_key
       ,b.engine_processed
from resiaddress_ods_fct_pda_summary_agg_v2 a
join resiaddress_ods_fct_aev3_comp_3rdeye b 
ON a.wml_id <> b.wml_id and a.dim_base_addr_key = b.dim_base_addr_key
where primary_key ilike '%XY%' and pda_type_desc ilike '%Suspect'
)
QUALIFY ROW_NUMBER() OVER(PARTITION BY EVENT_ID,wml_id,zone_id ORDER BY WML_ID ) =1