{{
    config(
        materialized='table',
        pre_hook= "
                    UPDATE {{ source('resiaddress_ods', 'fct_customer_identification') }} a
                    SET a.SERVICE_LAT = b.SERVICE_LAT
                    ,a.SERVICE_LON = b.SERVICE_LON
                    FROM {{ source('resiaddress_ods', 'ml_synthetic_route_subscription') }} b
                    WHERE a.EVENT_ID = b.EVENT_ID
                    AND a.SERVICE_LAT = 0 AND b.SERVICE_LAT IS NOT NULL
                    AND a.UPDATEDTM >= CURRENt_DATE() - 1 AND b.MODIFY_DTM >= CURRENT_DATE() - 1
                  "
    )
}}

with resiaddress_ods_ml_synthetic_route_subscription as (

    select wml_id
        ,arm_lift_datetime
        ,route_id
        ,site_cd
        ,route_key
        ,vehicle_no
        ,event_id
        ,parcel_centroid_lat
        ,parcel_centroid_lon
        ,service_lat
        ,service_lon
        ,confidence_level
        ,event_transaction_id
        ,route_date
        ,COALESCE(ROUTEMATERIAL,material_category) as material_category
        ,OWNER
        ,AQ_REDUCTION_FLAG_S1
        ,Y_PROB_WEIGHTED_S1
        ,modify_dtm
         from {{ source('resiaddress_ods', 'ml_synthetic_route_subscription') }}

),

resiaddress_ods_fct_customer_identification as (

    select * from {{ source('resiaddress_ods', 'fct_customer_identification') }}
),

CTE as
(
select * from resiaddress_ods_ml_synthetic_route_subscription
where ifnull(event_id,'') <> '' and ifnull(wml_id,'')<> ''  and modify_dtm >= dateadd(hour,-1, (select max(UPDATEDTM) from resiaddress_ods_fct_customer_identification)) 
--and modify_dtm >= dateadd(hour,-3,CURRENT_TIMESTAMP()) 
  )
,CTE2 as
(
select a.* from  resiaddress_ods_ml_synthetic_route_subscription a
  LEFT JOIN CTE b 
  ON a.wml_id = b.wml_id and a.route_id = b.route_id and a.route_key = b.route_key and TO_DATE(a.ARM_LIFT_DATETIME) = TO_DATE(b.ARM_LIFT_DATETIME) and a.SITE_CD =b.SITE_CD
  where ifnull(a.event_id,'') =''  and ifnull(a.wml_id,'')<>'' --and to_date(a.MODIFY_DTM) >= current_date()-1  
  and a.modify_dtm >= dateadd(hour,-1, (select max(UPDATEDTM) from resiaddress_ods_fct_customer_identification)) 
  --dateadd(hour,-3,CURRENT_TIMESTAMP()) 
  qualify row_number() over(partition by a.wml_id,a.route_key,a.route_id,to_date(a.arm_lift_datetime),a.site_cd order by a.wml_id )=1
),

CTE3 as 
(
select 
  replace(hash(concat(arm_lift_datetime::string,'-',route_key::string,'-',route_id::string,'-',ifnull(wml_id,'')::string,'-',coalesce(event_id::string,'0'))),'-','1')::string as primary_key,
        ifnull(wml_id,'') as wml_id,
        arm_lift_datetime,
        ifnull(route_id,'') as route_id,
        ifnull(site_cd,'') as site_cd,
        ifnull(route_key,'') as route_key,
        ifnull(vehicle_no,'') as vehicle_no,
        ifnull(event_id,'0') as event_id,
        ifnull(parcel_centroid_lat,'0.00') as parcel_centroid_lat,
        ifnull(parcel_centroid_lon,'0.00') as parcel_centroid_lon,
        ifnull(service_lat,'0.00') as service_lat,
        ifnull(service_lon,'0.00') as service_lon,
        ifnull(confidence_level,0.00) as confidence_level,
        ifnull(event_transaction_id,'') as event_transaction_id,
        route_date,
        ifnull(material_category,'') as material_category,
        ifnull(OWNER,'') as OWNER,
        ifnull(AQ_REDUCTION_FLAG_S1,'') as AQ_REDUCTION_FLAG_S1,
        ifnull(Y_PROB_WEIGHTED_S1,'0') as Y_PROB_WEIGHTED_S1
  from CTE
UNION ALL
SELECT replace(hash(concat(arm_lift_datetime::string,'-',route_key::string,'-',route_id::string,'-',ifnull(wml_id,'')::string,'-',coalesce(event_id::string,'0'))),'-','1')::string as primary_key,
        ifnull(wml_id,'') as wml_id,
        arm_lift_datetime,
        ifnull(route_id,'') as route_id,
        ifnull(site_cd,'') as site_cd,
        ifnull(route_key,'') as route_key,
        ifnull(vehicle_no,'') as vehicle_no,
        ifnull(event_id,'0') as event_id,
        ifnull(parcel_centroid_lat,'0.00') as parcel_centroid_lat,
        ifnull(parcel_centroid_lon,'0.00') as parcel_centroid_lon,
        ifnull(service_lat,'0.00') as service_lat,
        ifnull(service_lon,'0.00') as service_lon,
        ifnull(confidence_level,0.00) as confidence_level,
        ifnull(event_transaction_id,'') as event_transaction_id,
        route_date,
        CASE WHEN IFNULL(ltrim(rtrim(COALESCE(material_category,''))),'') IN ('ORG','ORGN','15','ORGANIC') THEN 'ORGANIC'
             WHEN IFNULL(ltrim(rtrim(COALESCE(material_category,''))),'') IN ('RCY','RCYL','RSSY','16','RECYCLABLE','SSRY','RECY','RBN','RECM') THEN 'RECYCLABLE'
             WHEN IFNULL(ltrim(rtrim(COALESCE(material_category,''))),'') IN ('GRNW','GREN','GREE','GRSS','17','YARD WASTE ORGANIC','ORGANIC YARD WASTE','YWAS') THEN 'YARD WASTE ORGANIC'
             WHEN IFNULL(ltrim(rtrim(COALESCE(material_category,''))),'') IN ('MSW') THEN 'MSW'
        ELSE ifnull(material_category,'') END as material_category,
        ifnull(OWNER,'') as OWNER,
        ifnull(AQ_REDUCTION_FLAG_S1,'') as AQ_REDUCTION_FLAG_S1,
        ifnull(Y_PROB_WEIGHTED_S1,'0') as Y_PROB_WEIGHTED_S1
  FROM CTE2
  ),

renamed as (

    select
        replace(hash(concat(a.arm_lift_datetime::string,'-',a.vehicle_no::string,a.route_key::string,'-',a.route_id::string,'-',ifnull(a.wml_id,'')::string,'-',coalesce(a.event_id::string,'0'))),'-','1')::string as primary_key,
        ifnull(a.wml_id,'') as wml_id,
        a.arm_lift_datetime,
        ifnull(a.route_id,'') as route_id,
        ifnull(a.site_cd,'') as site_cd,
        ifnull(a.route_key,'') as route_key,
        ifnull(a.vehicle_no,'') as vehicle_no,
        ifnull(a.event_id,'0') as event_id,
        ifnull(a.parcel_centroid_lat,'0.00') as parcel_centroid_lat,
        ifnull(a.parcel_centroid_lon,'0.00') as parcel_centroid_lon,
        ifnull(a.service_lat,'0.00') as service_lat,
        ifnull(a.service_lon,'0.00') as service_lon,
        ifnull(a.confidence_level,'0') as confidence_level,
        ifnull(a.event_transaction_id,'') as event_transaction_id,
        ifnull(a.route_date,'') as route_date,
        CASE WHEN a.material_category = '' THEN xa.material_category 
             WHEN a.material_category IN ('ORGANIC','YARD WASTE ORGANIC','ORGANIC YARD WASTE') THEN 'YARD WASTE ORGANIC'
             ELSE a.material_category END as material_category,
        ifnull(a.OWNER,'') as OWNER,
        ifnull(AQ_REDUCTION_FLAG_S1,'') as AQ_REDUCTION_FLAG_S1,
        ifnull(Y_PROB_WEIGHTED_S1,'0') as Y_PROB_WEIGHTED_S1
    from CTE3 a 
    --Assign material_category for records which dont have within same route
    LEFT JOIN (
                select distinct route_id,site_cd,vehicle_no,route_date,route_key,
                CASE WHEN material_category  IN ('ORGANIC','YARD WASTE ORGANIC','ORGANIC YARD WASTE') THEN 'YARD WASTE ORGANIC'
                            ELSE material_category END as material_category
                    from CTE where IFNULL(material_category,'') <> ''
            ) xa
            ON a.route_id = xa.route_id
            AND a.route_date = xa.route_date
            AND a.vehicle_no = xa.vehicle_no
            AND a.route_key = xa.route_key
    except
    select
        primary_key,
        ifnull(wml_id,'') as wml_id,
        arm_lift_datetime,
        ifnull(route_id,'') as route_id,
        ifnull(site_cd,'') as site_cd,
        ifnull(route_key,'') as route_key,
        ifnull(vehicle_no,'') as vehicle_no,
        ifnull(event_id,'0') as event_id,
        ifnull(parcel_centroid_lat,'0.00') as parcel_centroid_lat,
        ifnull(parcel_centroid_lon,'0.00') as parcel_centroid_lon,
        ifnull(service_lat,'0.00') as service_lat,
        ifnull(service_lon,'0.00') as service_lon,
        ifnull(confidence_level,'0') as confidence_level,
        ifnull(event_transaction_id,'') as event_transaction_id,
        ifnull(route_date,'') as route_date,
        CASE WHEN ifnull(material_category,'') IN ('ORGANIC','YARD WASTE ORGANIC','ORGANIC YARD WASTE') THEN 'YARD WASTE ORGANIC' 
             ELSE ifnull(material_category,'') END  as material_category ,
        ifnull(OWNER,'') as OWNER,
        ifnull(AQ_REDUCTION_FLAG_S1,'') as AQ_REDUCTION_FLAG_S1,
        ifnull(Y_PROB_WEIGHTED_S1,'0') as Y_PROB_WEIGHTED_S1
    from resiaddress_ods_fct_customer_identification
    where TO_DATE(UPDATEDTM) >= current_date()-30

) 

select * from renamed
