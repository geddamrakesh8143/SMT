{{
    config(
        
        materialized='table'

    )
}}

with fct_route_events as (

    select distinct 
                    service_date,
                    dim_org_site_key,
                    route_num,
                    dim_vehicle_key,
                    dim_route_exec_status_key,
                    material_category,
                    lob_cd,
                    sub_lob_cd,
                    lob_name
    from {{ ref('fct_route_events_hr') }}

),

fct_ml_synthetick_route_subscription as (

    select *   from {{ ref('fct_ml_synthetic_route_subscription_hr') }}

),

dim_cust_account_agg as (

    select * from {{ ref('dim_cust_account_agg') }}
),

resiaddress_ods_parcel_zone as (

    select * from {{ ref('ODS_PARCEL_ZONE') }}
),

presentation_common_dim_cust_agrmt_vw as (

    select * from {{ source('presentation_common', 'dim_cust_agrmt_vw') }}
),

resicontract_ods_geo_zone as (

    select * from {{ ref('ODS_GEO_ZONE') }}
),

resiaddress_ods_address_master_cleansed as (

    select * from {{ ref('ODS_ADDRESS_MASTER_CLEANSED') }}
    qualify row_number() over(partition by source_id order by source_id)=1
    
),

resiaddress_ods_fct_cust_account_agg as (

    select last_mas_no,date_cancelled,company
          ,customer_no
          ,library
          ,parcel_zone
    from {{ ref('dim_cust_account_agg') }}
    qualify row_number() over(partition by last_mas_no order by last_mas_no)=1

),

resiaddress_ods_fct_customer_grouping as (

    select * from {{ ref('fct_customer_grouping') }}
),

agg_serviced_info as (
                select distinct 
                     fml.wml_id
                    ,fml.arm_lift_datetime 
                    ,fml.route_id
                    ,fml.site_cd
                    ,fml.route_key 
                    ,fml.vehicle_no
                    ,case when ifnull(fml.material_category,'') = '' then ifnull(coalesce(syn.material_category,fre.material_category),'')
                        else fml.material_category end as material_category
                    ,pz.zone_ID
                    ,pz.zone_layer_name as parcel_zone
                    ,gz.LOB
                    ,fml.event_id
                    ,fml.primary_key
                    ,fre.lob_name
                    ,fre.lob_cd
                    ,fre.sub_lob_cd
                    ,fml.parcel_centroid_lat
                    ,fml.parcel_centroid_lon
                    ,fml.service_lat
                    ,fml.service_lon
                    ,fml.confidence_level
                    ,fml.route_date
                    ,fml.event_transaction_id
                    ,fml.OWNER
                    ,fml.AQ_REDUCTION_FLAG_S1
                    ,fml.Y_PROB_WEIGHTED_S1
                    from fct_ml_synthetick_route_subscription fml   
                    LEFT JOIN fct_route_events fre
                    ON fre.service_date = to_date(fml.arm_lift_datetime)
                        AND fre.route_num = fml.route_id
                        AND fml.site_cd = fre.dim_org_site_key
                        AND fml.route_key = fre.dim_route_exec_status_key
                        AND fml.vehicle_no = fre.dim_vehicle_key
                    LEFT JOIN resiaddress_ods_parcel_zone pz on pz.wml_id = fml.wml_id
                    LEFT JOIN resicontract_ods_geo_zone gz on pz.zone_id = gz.zone_id
                    LEFT JOIN (
                        select route_id , site_cd, route_key, vehicle_no, route_date, material_category
                         from (
                            --logic should fix issue where route coming with two materials pick the one with most records
                                select route_id , site_cd, route_key, vehicle_no, route_date, material_category,count(*) as counts from
                                 fct_ml_synthetick_route_subscription 
                                 where IFNULL(material_category,'') <> ''
                                 group by 1,2,3,4,5,6
                                )
                        QUALIFY ROW_NUMBER() OVER(PARTITION BY route_date,site_cd,route_key,route_id,vehicle_no order by counts desc ) = 1
                    ) syn ON to_date(fml.arm_lift_datetime) = syn.route_date
                        AND fml.route_id = syn.route_id
                        AND fml.site_cd = syn.site_cd
                        AND fml.route_key = syn.route_key
                        AND fml.vehicle_no = syn.vehicle_no
),

CTE1 as
(
    select agg.wml_id
          ,agg.primary_key
          ,agg.route_date
          ,agg.arm_lift_datetime 
          ,agg.event_transaction_id
          ,agg.route_id
          ,agg.site_cd
          ,agg.route_key 
          ,agg.vehicle_no
          ,agg.material_category
          ,agg.zone_id
          --,agg.parcel_zone
          --,agg.lob
          ,agg.event_id
          ,case when replace(date_cancelled,'0001-01-01','9999-01-01') >= to_date(agg.arm_lift_datetime ) 
                        AND fcag.SVCODE is not null 
                    then  ifnull(dcg.last_mas_no,0) 
                    else 0 end as customer_unique_no
          ,fcag.SVCODE
          ,fcag.SVCUNQ
          ,dcg.parcel_zone as customer_parcel_zone
          ,agg.parcel_zone as service_parcel_zone
          ,agg.lob_name
          ,agg.lob_cd
          ,agg.sub_lob_cd
          ,fcag.TOTAL_UNITS
          ,fcag.RESIDENCY_IDENTIFIER
          ,fcag.collect_info
          ,agg.parcel_centroid_lat
          ,agg.parcel_centroid_lon
          ,agg.service_lat
          ,agg.service_lon
          ,agg.confidence_level
          ,dcg.company
          ,dcg.customer_no
          ,dcg.library
          ,amc.address_number
          ,amc.street_name_pre_directional
          ,amc.street_name
          ,amc.street_name_post_type
          ,amc.place_name
          ,amc.state_name
          ,amc.occupancy_type
          ,amc.occupancy_identifier
          ,agg.OWNER AS OWNER
          ,agg.AQ_REDUCTION_FLAG_S1
          ,agg.Y_PROB_WEIGHTED_S1
          ,dmx.SRVC_CUST_NAME AS MAS_OWNER_NAME
          ,current_timestamp() as createdtm
          ,current_timestamp() as updatedtm
    from agg_serviced_info agg 
    LEFT JOIN resiaddress_ods_address_master_cleansed amc  
    on amc.source_id = agg.wml_id
    LEFT JOIN resiaddress_ods_fct_customer_grouping  fcag on  agg.wml_id = fcag.source_id and IFNULL(agg.material_category,'MSW') = IFNULL(fcag.WASTE_TYPE_DESC,'MSW')
    LEFT JOIN resiaddress_ods_fct_cust_account_agg dcg on dcg.last_mas_no = fcag.customer_unique_no
    LEFT JOIN presentation_common_dim_cust_agrmt_vw dmx on dcg.last_mas_no = try_to_number(dmx.CUST_AGRMT_UNIQUE_NUM)
       --AND ifnull(dcg.parcel_zone,'') = ifnull(agg.parcel_zone,'')
       --AND CASE WHEN dcg.parcel_zone = 'FRANCHISE' OR agg.LOB = 20 THEN 1=1 ELSE  ifnull(dcg.lob,'') = ifnull(agg.lob,'') END
    --QUALIFY ROW_NUMBER() OVER(PARTITION BY primary_key ORDER BY LOB_NM DESC, IFNULL(fcag.SVCODE,'') DESC,fcag.SVCUNQ)=1
),

customer_identification
as
(
    select *, DENSE_RANK() OVER(PARTITION BY wml_id,route_id,route_key,route_date,MATERIAL_CATEGORY ORDER BY wml_id,MATERIAL_CATEGORY,event_id,LOB_NAME DESC) as evr
            , dense_rank() over(PARTITION BY wml_id,route_id,route_key,route_date,MATERIAL_CATEGORY order by wml_id,MATERIAL_CATEGORY,customer_unique_no,LOB_NAME DESC) as cur
  from CTE1
)

select distinct 
           wml_id
          ,OWNER
          ,primary_key
          ,route_date
          ,arm_lift_datetime 
          ,event_transaction_id
          ,route_id
          ,site_cd
          ,route_key 
          ,vehicle_no
          ,material_category
          ,zone_id          
          ,event_id
          ,customer_unique_no
          ,SVCODE::VARCHAR(3) as SVCODE
          ,SVCUNQ
          ,customer_parcel_zone
          ,service_parcel_zone
          ,CASE WHEN lob_name is NULL THEN 'RESIDENTIAL' ELSE lob_name end as lob_name
          ,CASE WHEN lob_cd is NULL THEN 'R' else lob_cd END as lob_cd
          ,CASE WHEN sub_lob_cd is NULL and material_category = 'MSW' THEN 'RSSL'
                WHEN sub_lob_cd is NULL and material_category = 'RECYCLABLE' THEN 'RSSY'
                WHEN sub_lob_cd is NULL and material_category = 'ORGANIC YARD WASTE' THEN 'RSOR'
                WHEN sub_lob_cd is NULL and material_category = 'YARD WASTE ORGANIC' THEN 'RSYW'
            ELSE sub_lob_cd end as sub_lob_cd
          ,TOTAL_UNITS
          ,RESIDENCY_IDENTIFIER
          ,collect_info
          ,parcel_centroid_lat
          ,parcel_centroid_lon
          ,service_lat
          ,service_lon
          ,confidence_level
          ,company
          ,customer_no
          ,library
          ,address_number
          ,street_name_pre_directional
          ,street_name
          ,street_name_post_type
          ,place_name
          ,state_name
          ,occupancy_type
          ,occupancy_identifier
          ,AQ_REDUCTION_FLAG_S1
          ,Y_PROB_WEIGHTED_S1
          ,MAS_OWNER_NAME
          ,createdtm
          ,updatedtm
from
(
select distinct
           wml_id
          ,OWNER
          ,primary_key
          ,route_date
          ,arm_lift_datetime 
          ,route_id
          ,event_transaction_id
          ,site_cd
          ,route_key 
          ,vehicle_no
          ,material_category
          ,zone_id          
          ,event_id
          ,customer_unique_no
          ,SVCODE
          ,SVCUNQ
          ,customer_parcel_zone
          ,service_parcel_zone
          ,lob_name
          ,lob_cd
          ,sub_lob_cd
          ,TOTAL_UNITS
          ,RESIDENCY_IDENTIFIER
          ,collect_info
          ,parcel_centroid_lat
          ,parcel_centroid_lon
          ,service_lat
          ,service_lon
          ,confidence_level
          ,company
          ,customer_no
          ,library
          ,address_number
          ,street_name_pre_directional
          ,street_name
          ,street_name_post_type
          ,place_name
          ,state_name
          ,occupancy_type
          ,occupancy_identifier
          ,AQ_REDUCTION_FLAG_S1
          ,Y_PROB_WEIGHTED_S1
          ,MAS_OWNER_NAME
          ,createdtm
          ,updatedtm
     from customer_identification where evr = cur
     UNION ALL
     select distinct
           wml_id
          ,OWNER
          ,primary_key
          ,route_date
          ,arm_lift_datetime 
          ,route_id
          ,event_transaction_id
          ,site_cd
          ,route_key 
          ,vehicle_no
          ,material_category
          ,zone_id          
          ,event_id
          ,customer_unique_no
          ,SVCODE
          ,SVCUNQ
          ,customer_parcel_zone
          ,service_parcel_zone
          ,lob_name
          ,lob_cd
          ,sub_lob_cd
          ,TOTAL_UNITS
          ,RESIDENCY_IDENTIFIER
          ,collect_info
          ,parcel_centroid_lat
          ,parcel_centroid_lon
          ,service_lat
          ,service_lon
          ,confidence_level
          ,company
          ,customer_no
          ,library
          ,address_number
          ,street_name_pre_directional
          ,street_name
          ,street_name_post_type
          ,place_name
          ,state_name
          ,occupancy_type
          ,occupancy_identifier
          ,AQ_REDUCTION_FLAG_S1
          ,Y_PROB_WEIGHTED_S1
          ,MAS_OWNER_NAME
          ,createdtm
          ,updatedtm
     from CTE1 where event_id not in (select event_id from customer_identification where evr = cur)
     QUALIFY ROW_NUMBER() OVER(PARTITION BY primary_key ORDER BY lob_name DESC, IFNULL(SVCODE,'') DESC,SVCUNQ)=1
)  QUALIFY ROW_NUMBER() OVER(PARTITION BY primary_key ORDER BY lob_name DESC, IFNULL(SVCODE,'') DESC,SVCUNQ)=1

