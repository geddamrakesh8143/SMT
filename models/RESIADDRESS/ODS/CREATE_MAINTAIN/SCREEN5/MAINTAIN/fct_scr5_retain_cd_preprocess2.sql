{{
    config(
        materialized='table'
    )
}}

with resiaddress_ods_fct_scr5_zone_rfa_preprocess1 as 
(
    select * from {{ ref('fct_scr5_zone_rfa_preprocess1') }}
),

reference_ods_dim_mas_customer_material_type as 
(
    select * from {{ source('reference_ods', 'dim_mas_customer_material_type') }}
)

select
        a.CUSTOMER_UNIQUE_NO,
		a.occurs,
        a.ZONE_ID,
        a.WML_ID,
        a.SERVICEQTY,
        a.WASTELEVELCATEGORY,
        a.MASSERVICECODE,
        a.ROUTE_NUM,
        a.SERVICEDAY,
        a.day_of_week,
        a.cf_day_seq_num,
        a.CNTRANK,
        a.ROUTE_GROUP_NUM,
        a.ROUT_GROUP_NUM_AGG,
        a.mas_master_bill_cust_num,
        mt.material_type,
        mt.service_cd_arr,
        a.Reason1,
        a.Reason2,
        a.Reason3,
        case when mt.zone_id is null then 'Dont Retain Service Codes' else 'Retain Service Codes' end as Reason4 -- -4 --> Records who service code should not be retained
        from resiaddress_ods_fct_scr5_zone_rfa_preprocess1 a
        left join reference_ods_dim_mas_customer_material_type mt on a.zone_id = mt.zone_id and a.wastelevelcategory = mt.material_type