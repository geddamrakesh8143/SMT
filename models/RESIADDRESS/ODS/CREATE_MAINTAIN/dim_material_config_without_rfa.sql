{{
    config(
        materialized='table'
        ,pre_hook  = "
                        update {{ source('reference_ods', 'dim_customer_route_config') }} a
                        set a.ACTIVE_FLG = 'Y'
                    "
        ,post_hook = "
                        update {{ source('reference_ods', 'dim_customer_route_config') }} a
                        set a.ACTIVE_FLG = 'N'
                        from {{ source('resiaddress_ods', 'dim_material_config_without_rfa') }} b 
                        where (a.zone_id = b.zone_id 
                        and b.waste_type_descr = a.material_type)
                        or (
                            a.material_type = 'BULK' 
                            and a.zone_id in 
                                    (
                                        select distinct zone_id from {{ source('presentation_resiaddress', 'dim_customer_mas_config_vw') }}
                                        where mas_master_bill_cmpny_cd is null and mas_master_bill_cust_num is null
                                    )
                            )
                    "
    )
}}

with resiaddress_ods_fct_pda_summary_agg_v2 as  (
        
        select a.* from {{ source('resiaddress_ods', 'fct_pda_summary_agg_v2') }} a 
        where pda_type_desc in (
                                 'Active Cutoff/Active Written off Serviced not Routed'
                                ,'Suspect'
                                ,'Active Serviced Routed'
                                ,'Active Serviced not Routed'
                                ,'Active Cutoff/Active Written off Serviced Routed'
                                )
),

presentation_resiaddress_dim_customer_mas_config_vw as 
(
    select distinct zone_id from {{ source('presentation_resiaddress', 'dim_customer_mas_config_vw') }}
    where mas_master_bill_cmpny_cd is null and mas_master_bill_cust_num is null
),

resiaddress_ods_dim_customer_srvc_agg_preprocess2 as  (
        
        select * from {{ ref('dim_customer_srvc_agg_preprocess2') }}
        where wml_id is not null and pda_type_desc not ilike '%EXCLUDED%'

),

threshold_calculations as  
(
select  zone_id
      , waste_type_descr
      , total_records
      , serviced_records
      , threshold
from 
    (
      select a.zone_id
            ,b.waste_type_descr
            ,a.total_records
            ,b.serviced_records
            ,(b.serviced_records/a.total_records)*100 threshold
      from 
          (
              select a.zone_id, 
                     count(distinct a.wml_id) total_records 
              from resiaddress_ods_fct_pda_summary_agg_v2 a group by 1
          ) a
      join 
          (
              select zone_id,
                     waste_type_descr,
                     count(distinct wml_id) serviced_records 
              from resiaddress_ods_dim_customer_srvc_agg_preprocess2
              group by 1,2
              order by 1
          ) b 
       on a.zone_id = b.zone_id
      ) 
),

zone_id_list as 
(
    select distinct zone_id from {{ ref('dim_customer_srvc_agg_preprocess2') }}
),

material_type as 
(
    select distinct material_type from {{ source('reference_ods', 'dim_customer_route_config') }}
),

pre_calculations as 
(
    select  zone_id
          , material_type
    from  zone_id_list
    cross join material_type
)

select * from  
(
    select a.zone_id 
          ,coalesce(b.waste_type_descr,a.material_type) as waste_type_descr
          ,total_records
          , serviced_records
          ,ifnull(threshold,0) as threshold 
    from pre_calculations a 
    left join threshold_calculations b 
    on a.zone_id = b.zone_id 
    and b.waste_type_descr = a.material_type
) x
where zone_id in (select distinct zone_id from presentation_resiaddress_dim_customer_mas_config_vw)
and 
     (
      (waste_type_descr = 'SSRY' and threshold < 40)
   or (waste_type_descr = 'MSW' and threshold < 35)
   or (waste_type_descr = 'Unknown' and threshold < 40)
   or (waste_type_descr = 'YWAS' and threshold < 25)
      )