{{
    config(
        materialized='incremental',
        unique_key='MD5_HASH_KEY',
        incremental_strategy='merge',
        post_hook="DELETE FROM {{ source('resiaddress_ods', 'ml_synthetic_route_subscription') }} WHERE CREATE_DTM <=  (SELECT MAX(CREATE_DTM) FROM {{ source('resiaddress_ods', 'ml_synthetic_route_subscription_history') }})"
    )
}}

with ML_SYNTHETIC_ROUTE_SUBSCRIPTION_ODS  as (

    select * from {{ source('resiaddress_ods', 'ml_synthetic_route_subscription') }}
     WHERE CREATE_DTM < DATEADD('days', (SELECT ATTR_VALUE FROM {{ source('reference_ods', 'st_config_attr') }}
                            WHERE CONFIG_ID_1='ML_SYNTHETIC_ROUTE_SUBSCIPTION_ODS_HISTORY'), CURRENT_TIMESTAMP())
     AND CREATE_DTM >=  (SELECT MAX(CREATE_DTM) FROM {{ source('resiaddress_ods', 'ml_synthetic_route_subscription_history') }})
)

SELECT *,
MD5(CONCAT(COALESCE(TRANSACTION_ID,'0'),
 COALESCE(VEHICLE_NO,'0'),
 COALESCE(ROUTE_ID,'0'),
 COALESCE(ROUTE_KEY,'0'),
 COALESCE(SITE_CD,'0'),
 COALESCE(EDGE_ID,'0'),
 COALESCE(WML_ID,'0'),
 COALESCE(OWNER,'0'),
 COALESCE(ADDRESS,'0'),
 COALESCE(CITY,'0'),
 COALESCE(STATE,'0'),
 COALESCE(ZIP,'0'), 
 COALESCE(EVENT_ID,'0'), 
 COALESCE(EVENT_TRANSACTION_ID,'0'),
 COALESCE(MATERIAL_CATEGORY,'0'),
 COALESCE(ROUTEMATERIAL,'0'),
 COALESCE(ROUTE_DATE,'0'),
 COALESCE(CONFIDENCE_LEVEL,'0'),
 COALESCE(SERVICE_LAT,'0'),
 COALESCE(SERVICE_LON,'0'),
 COALESCE(PARCEL_CENTROID_LAT,'0'),
 COALESCE(PARCEL_CENTROID_LON,'0'),
 COALESCE(AQ_REDUCTION_FLAG_S1,'0'),
 COALESCE(Y_PROB_WEIGHTED_S1,'0'))) MD5_HASH_KEY,
 CURRENT_TIMESTAMP() ARCHIVE_LOADTIMESTAMP
 FROM ML_SYNTHETIC_ROUTE_SUBSCRIPTION_ODS 
