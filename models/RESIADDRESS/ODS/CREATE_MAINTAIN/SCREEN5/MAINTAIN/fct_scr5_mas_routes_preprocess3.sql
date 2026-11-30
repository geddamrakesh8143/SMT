{{
    config(
        materialized='table'
    )
}}

with resiaddress_ods_fct_scr5_retain_cd_preprocess2 as 
(
    select * from {{ ref('fct_scr5_retain_cd_preprocess2') }}
),

resiaddress_ods_dim_cust_mas_routes_elg as 
(
    select * from {{ source('resiaddress_ods', 'dim_cust_mas_routes_elg_vw') }}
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
        fr.mas_svc_cd as svcode,
        fr.route_num as svroutnumb,
        fr.fr_route_num,
        fr.svcunq,
        fr.svextamt,
        fr.svqnty,
        CASE WHEN fr.customer_unique_no is not null THEN
            decode(fr.ent_matrl_cd,
                            'MSRE', 'MSW', 
                            'RECYM', 'SSRY',
                            'GWYM', 'YWAS',
                            'BULK', 'BULK',
                            null, 'Unknown') 
            ELSE
                a.WASTELEVELCATEGORY END as decode_wastestream,
        fr.ent_matrl_cd,
        fr.ent_matrl_nm,
        fr.modify_dt,
        fr.day_of,
        fr.SRVC_DAY_SEQ,
        fr.MNTH_SRVC_OCCUR_CD,
        a.material_type,
        a.service_cd_arr,
        listagg(fr.fr_route_num) OVER (PARTITION BY a.customer_unique_no, fr.svcunq) as agg_routes,
        a.Reason1, 
        a.Reason2, 
        a.Reason3, 
        a.Reason4, 
        case when fr.mas_svc_cd is null then 'Records with No Service Codes in MAS' else 'Records with Service Codes in MAS' end as Reason5  
        from resiaddress_ods_fct_scr5_retain_cd_preprocess2 a
        left join resiaddress_ods_dim_cust_mas_routes_elg fr on a.CUSTOMER_UNIQUE_NO = fr.customer_unique_no
                        and (decode(fr.ent_matrl_cd,
                            'MSRE', 'MSW', 
                            'RECYM', 'SSRY',
                            'GWYM', 'YWAS',
                            'BULK', 'BULK',
                            null, 'Unknown') = a.wastelevelcategory or
                fr.mas_svc_cd = a.masservicecode) --and (cf_day_seq_num is null or equal_null(CF_DAY_SEQ_NUM,SRVC_DAY_SEQ) )

        