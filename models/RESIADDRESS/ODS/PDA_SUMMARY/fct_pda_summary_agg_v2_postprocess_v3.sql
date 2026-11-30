
--Multi family address mark them as active serviced or suspect if one of the address is serviced.
{{
    config(
         materialized='table'
        ,post_hook = "
                        update {{ source('resiaddress_ods', 'fct_pda_summary_agg_v2') }} a
                        set a.pda_type_desc = case when a.pda_type_desc ilike 'Active Not Serviced Routed%' and b.X = 'Serviced' THEN 'Active Serviced Routed'
                                                   when a.pda_type_desc ilike 'Active Not Serviced not Routed%' and b.X = 'Serviced' THEN 'Active Serviced not Routed'
                                                   when a.pda_type_desc ilike 'Active Cutoff/Active Written off Not Serviced Not Routed%' and b.X = 'Serviced' THEN 'Active Cutoff/Active Written off Serviced not Routed'
                                                   when a.pda_type_desc ilike 'Active Cutoff/Active Written off Not Serviced Routed%' and b.X = 'Serviced' THEN 'Active Cutoff/Active Written off Serviced Routed'
                                                   when a.pda_type_desc ilike 'Suspect Not Serviced%' and b.X = 'Serviced' THEN 'Suspect'
                                               else a.pda_type_desc end
                            ,a.PRIMARY_KEY = case when a.pda_type_desc ilike 'Active Serviced Routed%' THEN a.PRIMARY_KEY
                                                  when a.pda_type_desc ilike 'Active Serviced not Routed%' THEN a.PRIMARY_KEY
                                                  when a.pda_type_desc ilike 'Active Cutoff/Active Written off Serviced not Routed%' THEN a.PRIMARY_KEY
                                                  when a.pda_type_desc ilike 'Active Cutoff/Active Written off Serviced Routed%' THEN a.PRIMARY_KEY
                                                  when a.pda_type_desc ilike 'Suspect' THEN a.PRIMARY_KEY
                                             else concat(a.PRIMARY_KEY,'XY') end
                        from {{ source('resiaddress_ods', 'fct_pda_summary_agg_v2_postprocess_v3') }} b 
                        where a.dim_base_addr_key = b.dim_base_addr_key 
                        and a.zone_id = b.zone_id
                    "
    )
}}

WITH resiaddress_ods_fct_pda_summary_agg_v2 as (

    select * from {{ source('resiaddress_ods', 'fct_pda_summary_agg_v2') }}
)

select * from 
            (
            select dim_base_addr_key
                   ,zone_id
                   ,count(distinct pda_type_desc)
                   ,MAX(case when pda_type_desc ilike 'Active Serviced%' THEN 'Serviced' 
                             when pda_type_desc ilike 'Active Cutoff/Active Written off Serviced%' THEN 'Serviced' 
                             when pda_type_desc ilike 'Suspect' THEN 'Serviced'
                        else 'Not Serviced' END
                        )  as X 
                   ,MIN(case when pda_type_desc ilike 'Active Serviced%' THEN 'Serviced' 
                             when pda_type_desc ilike 'Active Cutoff/Active Written off Serviced%' THEN 'Serviced' 
                             when pda_type_desc ilike 'Suspect' THEN 'Serviced'
                         else 'Not Serviced' END
                        ) as Y
            from resiaddress_ods_fct_pda_summary_agg_v2
            group by 1,2
            having count(distinct pda_type_desc)>1
            ) where X <> Y
/*and dim_base_addr_key in (
                            select distinct dim_base_addr_key 
                                from (
                                        select dim_base_addr_key, 
                                                count(distinct dim_address_key) 
                                        from resiaddress_ods_fct_pda_summary_agg_v2 group by 1 having count(distinct dim_address_key)>1
                                     ) x
                        )
*/
