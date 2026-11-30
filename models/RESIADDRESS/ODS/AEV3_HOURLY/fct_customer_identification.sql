{{
    config(
        materialized='incremental',
        unique_key=['route_date','primary_key']  ,
        merge_exclude_columns=['createdtm']

    )
}}

with 

fct_customer_identification_hr as (

    select *   from {{ ref('fct_customer_identification_hr') }}

)

select   wml_id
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
from fct_customer_identification_hr

