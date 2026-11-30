-- Final agg table for PDA process
{{
    config(
        materialized='table',
        post_hook = "
                        update {{ source('resiaddress_ods', 'fct_pda_summary_agg_v2') }} a 
                    set a.pda_type_desc = b.pda_type_desc
                    ,a.lob = b.lob
                    ,a.LAST_MAS_NO = b.LAST_MAS_NO
                    ,a.AGRMT_STATUS_CD = b.AGRMT_STATUS_CD
                    ,a.DIM_PRICING_CUST_CLASS_KEY = b.DIM_PRICING_CUST_CLASS_KEY
                    ,a.SERVICE_DAYS = b.SERVICE_DAYS
                    ,a.ZONE_LAYER_NAME = b.ZONE_LAYER_NAME
                    ,a.ACCOUNT_CANCEL_DATE = b.ACCOUNT_CANCEL_DATE
                    ,a.ACCOUNT_CREATE_DATE = b.ACCOUNT_CREATE_DATE
                    ,a.PARCEL_BUSINESS = b.PARCEL_BUSINESS
                    ,a.CITYBILL_DELTA_IND = b.CITYBILL_DELTA_IND
                    ,a.PRIMARY_KEY = concat(a.PRIMARY_KEY,'FU')
                    from   {{ source('resiaddress_ods', 'fct_pda_summary_agg_v2_postprocess_v1') }} b 
                    where a.wml_id = b.wml_id and a.zone_id = b.zone_id
        
                    "
    )
}}

WITH resiaddress_ods_fct_pda_summary_agg_v2 as (

    select * from {{ source('resiaddress_ods', 'fct_pda_summary_agg_v2') }}
),

cte AS (
    select v_suspects.wml_id, 
                                v_actives.pda_type_desc, 
                                v_actives.LOB,
                                v_actives.ZONE_ID,
                                v_actives.LAST_MAS_NO,
                                v_actives.AGRMT_STATUS_CD,
                                v_actives.DIM_PRICING_CUST_CLASS_KEY,
                                v_actives.SERVICE_DAYS,
                                v_actives.ZONE_LAYER_NAME,
                                v_actives.ACCOUNT_CANCEL_DATE,
                                v_actives.ACCOUNT_CREATE_DATE,
                                v_actives.PARCEL_BUSINESS,
                                v_actives.CITYBILL_DELTA_IND
                            from resiaddress_ods_fct_pda_summary_agg_v2 v_suspects
                            join resiaddress_ods_fct_pda_summary_agg_v2 v_actives
                            on v_suspects.address_number = v_actives.address_number
                            and equal_null(v_suspects.street_name_pre_directional, v_actives.street_name_pre_directional)
                            and equal_null(v_suspects.street_name, v_actives.street_name)
                            and equal_null(v_suspects.street_name_post_type, v_actives.street_name_post_type)
                            and equal_null(v_suspects.occupancy_identifier, v_actives.occupancy_identifier)
                            and equal_null(v_suspects.state_name, v_actives.state_name)
                            and equal_null(v_suspects.zone_layer_name, v_actives.zone_layer_name)
                            where v_suspects.pda_type_desc like 'Suspect%'
                            and v_actives.pda_type_desc like 'Active%'
                            and haversine(v_suspects.service_lat, v_suspects.service_lon, v_actives.service_lat, v_actives.service_lon) < .5
                    qualify row_number() over(partition by v_suspects.wml_id, v_actives.zone_id order by v_suspects.wml_id, v_actives.zone_id)=1
        )
SELECT  * FROM CTE a
