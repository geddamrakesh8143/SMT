/*
update {{ source('reference_ods', 'dim_customer_route_config') }} a
                        set a.OCCURS = CASE WHEN b.OCCURS = 'W' THEN NULL 
                                            WHEN b.OCCURS = 'x1234' THEN '1234' 
                                       ELSE b.OCCURS END
                        from {{ source('resiaddress_ods', 'dim_material_config_without_rfa_occurs') }} b 
                        where a.ACTIVE_FLG = 'Y' and a.zone_id = b.zone_id 
                        and CASE WHEN b.material_category  IN ('ORGANIC','YARD WASTE ORGANIC','ORGANIC YARD WASTE') THEN 'YWAS' 
                                 WHEN b.material_category  IN ('RECYCLABLE') THEN 'SSRY' END = a.material_type
*/

{{
    config(
        materialized='table'
        ,pre_hook  = "
                        update {{ source('reference_ods', 'dim_customer_route_config') }} a
                        set a.OCCURS = NULL
                        where a.zone_id in 
                                    (
                                        select distinct zone_id from {{ source('presentation_resiaddress', 'dim_customer_mas_config_vw') }}
                                        where mas_master_bill_cmpny_cd is null and mas_master_bill_cust_num is null
                                    )
                    "
        ,post_hook = "
                        {{
                            occurs_update_without_rfa(  source('reference_ods', 'dim_customer_route_config')
                                                       ,source('resiaddress_ods', 'dim_material_config_without_rfa_occurs')
                                                       ,source('presentation_resiaddress', 'dim_customer_mas_config_vw')
                                                    )
                        }}
                    "
    )
}}

with presentation_resiaddress_dim_customer_mas_config_vw as (

    select * from {{ source('presentation_resiaddress', 'dim_customer_mas_config_vw') }}
    where mas_master_bill_cmpny_cd is null and mas_master_bill_cust_num is null

)

select * from {{ source('resiaddress_ods', 'dim_material_config_without_rfa_occurs_vw') }} 
        where zone_id in (select distinct zone_id from presentation_resiaddress_dim_customer_mas_config_vw)

