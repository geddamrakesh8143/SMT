{{
    config(
        materialized="table"
    )
}}


{%- set master_agrmt_cols = get_all_columns_for_source(source('salesforce_ods', 'target_master_agreement__c_vw'),prefix='\tma.') -%}

with salesforce_ods_target_master_agreement__c_vw as (
	select * from {{ source('salesforce_ods', 'target_master_agreement__c_vw') }}
),

salesforce_ods_target_account_vw as (
	select * from {{ source('salesforce_ods', 'target_account_vw') }}
),

salesforce_ods_target_market_area_table__c_vw as (
	select * from {{ source('salesforce_ods', 'target_market_area_table__c_vw') }}
),

salesforce_ods_target_erp_facility__c_vw as (
    select * from {{ source('salesforce_ods','target_erp_facility__c_vw') }}
)



SELECT
{{ master_agrmt_cols }},
    case
        when ac.name ilike '%}%' then split_part(ac.name,'"',4)
        else ac.name
        end as account_name,
    ac.ads_account_owner__c AS ACCOUNT_OWNER_NAME,
    ac.billing_full_address__c as ACCOUNT_BILLING_FULL_ADDRESS,
    erp.NAME AS ERP_FACILITY_NAME,
    erp.facility_id__c AS FACILITY_ID,
    mat.NAME AS MARKET_AREA,
    mat.address__c as WM_AFFILIATED_ADDRESS
FROM salesforce_ods_target_master_agreement__c_vw ma
LEFT JOIN salesforce_ods_target_account_vw ac
    ON ma.account__c = ac.id
LEFT JOIN salesforce_ods_target_erp_facility__c_vw erp
    ON erp.id = ma.erp_facility__c
LEFT JOIN salesforce_ods_target_market_area_table__c_vw mat
    ON ac.MARKET_AREA__C = mat.ID
qualify row_number() over (
    partition by ma.name
    order by ma.name asc
) = 1