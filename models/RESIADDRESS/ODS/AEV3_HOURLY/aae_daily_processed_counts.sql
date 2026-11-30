{{
    config(
        materialized='table'
    )
}}

with resiaddress_ods_fct_customer_identification as  (
        
        select * from {{ source('resiaddress_ods', 'fct_customer_identification') }} where route_date >= CURRENT_DATE()-60

),

presentation_common_dim_org_site_vw as (

    select * from {{ source('presentation_common', 'dim_org_site_vw') }}
),

resiaddress_ods_not_outs as (

    select * from {{ source('resiaddress_ods', 'not_outs') }} where route_execution_date >= current_date()-60
),

resiaddress_ods_address_master_cleansed as (

    select * from {{ source('resiaddress_ods', 'address_master_cleansed') }}
)

select  a.route_date::STRING AS route_date
       ,a.route_id::STRING   AS route_id
       ,a.route_key::STRING  AS route_key
       ,a.site_cd::STRING    AS site_cd
       ,a.vehicle_no::STRING AS vehicle_no
       ,a.site_name::STRING  AS site_name
       ,a.mkt_area_name::STRING AS mkt_area_name
       ,a.material_category::STRING AS material_category
       ,ifnull(a.total_records,0)::STRING  as record_cnt
       ,ifnull(a.total_address_cnt,0)::STRING as address_cnt
       ,ifnull(a.total_events,0)::STRING as event_cnt
       ,ifnull(a.event_address_cnt,0)::STRING as event_addr_cnt
       --,ifnull(a.events_customer_association,0) as events_customer_association
       --,ifnull(a.events_no_customer_association,0) as events_no_customer_association
       --,ifnull(a.inflation_records,0) as inflation_records
       ,ifnull(a.not_outs,0)::STRING as srm_notouts
       ,ifnull(b.total_requests,0)::STRING as eadm_notouts
       ,ifnull(b.notout_address_cnt,0)::STRING as notout_address_cnt
       ,ifnull(b.videos_requested,0)::STRING as videos_requested
       ,ifnull(b.videos_to_request,0)::STRING as videos_to_request
       ,ifnull(b.videos_received,0)::STRING as videos_received
       ,ifnull(b.videos_not_received,0)::STRING as videos_not_received
       ,TO_DECIMAL(ifnull(b.percentage_of_videos_received,0.00)) as percentage_of_videos_received
       ,CASE WHEN ifnull(a.event_address_cnt,0.00) > 0 
            THEN TO_DECIMAL((ifnull(b.notout_address_cnt,0.00)/(ifnull(b.notout_address_cnt,0.00)+ifnull(a.event_address_cnt,0.00)))*100) 
        ELSE 0.00 END as percentage_of_notouts_to_addr
from 
(
select  a.route_date
       ,a.route_id
       ,a.route_key
       ,a.site_cd
       ,a.vehicle_no
       ,site_name
       ,mkt_area_name
       ,material_category
       ,count(*) as total_records
       ,count(distinct c.dim_address_key) as total_address_cnt
       ,sum(case when event_id <> '0' then 1 else 0 end) as total_events
       ,event_address_cnt
       ,sum(case when a.customer_unique_no <> '0' and a.event_id <> '0' then 1 else 0 end) as events_customer_association
       ,sum(case when a.customer_unique_no <> '0' and a.event_id = '0' and a.parcel_centroid_lat <> 0 then 1 else 0 end) as not_outs 
       ,sum(case when a.customer_unique_no <> '0' and a.event_id = '0' and a.parcel_centroid_lat = 0 then 1 else 0 end) as inflation_records
       ,sum(case when a.customer_unique_no = '0' and a.event_id <> '0' then 1 else 0 end) as events_no_customer_association
from (
    select * from resiaddress_ods_fct_customer_identification
    qualify dense_rank() over(partition by route_date,route_id,route_key,site_cd,vehicle_no,wml_id 
    order by (case when event_id <> '0' then 1 else 0 end) desc)=1
    ) a
JOIN presentation_common_dim_org_site_vw b 
ON a.SITE_CD = b.SITE_CD
JOIN resiaddress_ods_address_master_cleansed c 
ON c.source_id = a.wml_id
JOIN (
    select a.route_date,route_id,route_key,site_cd,vehicle_no, count(distinct c.dim_address_key) as event_address_cnt 
        from resiaddress_ods_fct_customer_identification a
     join resiaddress_ods_address_master_cleansed c 
        ON c.source_id = a.wml_id
    where event_id <> '0' AND dim_address_key is not null
    group by 1,2,3,4,5
)d 
ON  a.route_date = d.route_date
    and a.route_id = d.route_id
    and a.route_key = d.route_key
    and a.site_cd   = b.site_cd
    and a.vehicle_no = d.vehicle_no
where a.route_date >= CURRENT_DATE() - 30
group by 1,2,3,4,5,6,7,8,12
order by 1 desc
) a 
left join 
(
    select   CREATE_DTM
            ,route_execution_date
            ,route_num
            ,hauling_site
            ,vehicle_no
            ,route_order_key
            ,COUNT(*) as total_requests
            ,count(distinct dim_address_key) as notout_address_cnt
            ,SUM(case when RESPONSE_RECEIVED is not null then 1 else 0 end) as videos_requested
            ,SUM(case when RESPONSE_RECEIVED is null then 1 else 0 end) as videos_to_request
            ,SUM(case when RESPONSE_RECEIVED is not null AND VIDEO_STATUS is not null then 1 else 0 end) as videos_received
            ,SUM(case when RESPONSE_RECEIVED is not null AND VIDEO_STATUS is  null then 1 else 0 end) as videos_not_received
            ,case when ifnull(videos_requested,0)>0 then (videos_received/videos_requested)*100 else 0 end AS percentage_of_videos_received
    from resiaddress_ods_not_outs a
    join resiaddress_ods_address_master_cleansed c 
        ON c.source_id = a.wml_id
    where CREATE_DTM is not null  AND JSON_STRING NOT LIKE '%0.00000%' 
    --and hauling_site in (select distinct sitenumber from resiaddress_ods_srm_enabled_sites )
    group by 1,2,3,4,5,6
    order by 1 desc
) b 
on b.route_execution_date = a.route_date
AND a.site_cd = b.hauling_site
AND a.vehicle_no = b.vehicle_no
AND a.route_id = b.route_num
AND a.route_key = b.route_order_key
where ifnull(a.material_category,'') <> ''