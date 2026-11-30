{{
    config(
        materialized="view"
    )
}}

with resicontract_ods_geo_zone as (
    select * from {{ source('resicontract_ods','geo_zone')}}
),

reference_ods_dim_customer_mas_config as (
    select * from {{ source('reference_ods', 'dim_customer_mas_config')}}
)

select
    t1.contract_id as master_agreement_id,
    listagg(distinct t2.MAS_MASTER_BILL_CMPNY_CD||'-'||t2.MAS_MASTER_BILL_CUST_NUM, ', ')
        within group (
            order by t2.MAS_MASTER_BILL_CMPNY_CD||'-'||t2.MAS_MASTER_BILL_CUST_NUM
        ) AS MAS_MASTER_BILLING_ACCOUNT_NUMBER,
    listagg(distinct substring(t2.MAS_LIBRARY_NAME,7),', ') within group (order by substring(t2.MAS_LIBRARY_NAME,7)) as MAS_LIBRARY,
    listagg(distinct t2.MAS_MASTER_BILL_CMPNY_CD,', ') within group (order by t2.MAS_MASTER_BILL_CMPNY_CD) AS MAS_COMPANY_CD,
    listagg(distinct t2.MAS_PRICE_GROUP_CD,', ') within  group (order by t2.MAS_PRICE_GROUP_CD) AS MAS_PRICE_GROUP_CD,
from resicontract_ods_geo_zone t1
join reference_ods_dim_customer_mas_config t2
on t1.zone_id = t2.zone_id
where contract_id is not null
group by contract_id