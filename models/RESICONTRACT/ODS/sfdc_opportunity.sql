{{
    config(
        materialized='table'
    )
}}


with salesforce_ods_target_master_agreement__c_vw as (

    select * from  {{ source('salesforce_ods', 'target_master_agreement__c_vw') }}
  
),

salesforce_ods_target_opportunity_vw as (

    select * from  {{ source('salesforce_ods', 'target_opportunity_vw') }}
  
),

salesforce_ods_target_ps_value_driver__c_vw as (

    select * from  {{ source('salesforce_ods', 'target_ps_value_driver__c_vw') }}
  
),

salesforce_ods_target_user_vw as (

    select * from  {{ source('salesforce_ods', 'target_user_vw') }}
  
),

salesforce_ods_target_account_vw as (

    select * from  {{ source('salesforce_ods', 'target_account_vw') }}
  
),

resicontract_stg_contract_tier_mapping as (
    select * from {{ ref('contract_tier_mapping') }}
),

first_calculations as (
    select
        a.MARKET_AREA__C::varchar AS MARKET_AREA,
        g.ADS_ACCOUNT_OWNER__C::varchar AS REP,
        g.NAME::varchar AS ACCOUNT_NAME,
        a.NAME::varchar AS OPPORTUNITY_NAME,
        a.STAGENAME::varchar AS STAGE,
        try_to_date(a.CONTRACT_EFFECTIVE_FROM_DATE__C) AS CONTRACT_EFFECTIVE_FROM,
        a.CONTRACT_TYPE__C::varchar AS CONTRACT_TYPE,
        a.DESCRIPTION::varchar AS DESCRIPTION,
        b.NAME::varchar AS PS_VALUE_DRIVER_NAME,
        b.CHANGE_TYPE__C::varchar AS CHANGE_TYPE,
        b.CHANGE_REASON__C::varchar AS CHANGE_REASON,
        ZEROIFNULL(TRY_TO_NUMBER(b.PERM_VALUE__C::varchar,38,2)) AS NET_MONTHLY_PERM_$_VALUE,
        ROUND(NET_MONTHLY_PERM_$_VALUE*12,2) AS ANNUALIZED_VALUE,
        ZEROIFNULL(TRY_TO_NUMBER(b.TEMPORARY_VALUE__C::varchar,38,2)) AS TEMP_$_VALUE,
        d.NAME::varchar AS RELATED_MASTER_AGREEMENT,
        d.PRIMARY_SERVICE_OFFERING__C::varchar AS PRIMARY_SERVICE_OFFERING,
        d.STATUS__C::varchar AS STATUS,
        ZEROIFNULL(TRY_TO_NUMBER(d.CURRENT_MONTHLY_VALUE__C::varchar,38,2)) AS CURRENT_MONTHLY_VALUE,
        try_to_date(d.FINAL_EXPIRATION_DATE__C) AS MSA_EXPIRATION_DATE,
        try_to_date(d.AGREEMENT_START_DATE__C) AS MSA_START_DATE,
        ZEROIFNULL(TRY_TO_NUMBER(d.CURRENT_MONTHLY_VALUE__C::varchar,38,2)) AS MSA_MONTHLY_PERM,
        ZEROIFNULL(TRY_TO_NUMBER(d.ANNUAL_BILLING_PERM__C::varchar,38,2)) AS ANNUAL_BILLING_PERM,
        ZEROIFNULL(TRY_TO_NUMBER(d.ANNUAL_BILLING_TEMP__C::varchar,38,2)) AS ANNUAL_BILLING_TEMP,
        ROUND(ANNUAL_BILLING_PERM/12,2) AS MONTHLY_VALUE,
        a.RETENTION_TYPE__C::varchar AS RETENTION_TYPE,
        a.RETENTION_REASON__C::varchar AS RETENTION_REASON,
        try_to_number(d.NUMBER_OF_HOUSEHOLDS__C::varchar) AS HOUSEHOLDS__C,
        ctm.TIER AS TIER
    From salesforce_ods_target_opportunity_vw as a
    inner join salesforce_ods_target_ps_value_driver__c_vw as b on a.id = b.opportunity__C
    left join salesforce_ods_target_user_vw as c on a. ownerid = c.id
    Left join salesforce_ods_target_master_agreement__c_vw as d on a.Related_Master_Agreement__c = d.Id
    left join salesforce_ods_target_account_vw as g on a.AccountId = g.Id
    left join resicontract_stg_contract_tier_mapping ctm on a.market_area__c = ctm.market_area
)

SELECT
    MARKET_AREA,
    REP,
    ACCOUNT_NAME,
    OPPORTUNITY_NAME,
    STAGE,
    
    SPLIT_PART(CONTRACT_EFFECTIVE_FROM,'-',2)||'/'||
    SPLIT_PART(CONTRACT_EFFECTIVE_FROM,'-',-1)||'/'||
    SPLIT_PART(CONTRACT_EFFECTIVE_FROM,'-',1) AS CONTRACT_EFFECTIVE_FROM,

    CONTRACT_TYPE,
    DESCRIPTION,
    PS_VALUE_DRIVER_NAME,
    CHANGE_TYPE,
    CHANGE_REASON,
    NET_MONTHLY_PERM_$_VALUE,
    ANNUALIZED_VALUE,
    TEMP_$_VALUE,
    RELATED_MASTER_AGREEMENT,
    PRIMARY_SERVICE_OFFERING,
    STATUS,
    CURRENT_MONTHLY_VALUE,

    SPLIT_PART(MSA_EXPIRATION_DATE,'-',2)||'/'||
    SPLIT_PART(MSA_EXPIRATION_DATE,'-',-1)||'/'||
    SPLIT_PART(MSA_EXPIRATION_DATE,'-',1) as MSA_EXPIRATION_DATE,
    
    SPLIT_PART(MSA_START_DATE,'-',2)||'/'||
    SPLIT_PART(MSA_START_DATE,'-',-1)||'/'||
    SPLIT_PART(MSA_START_DATE,'-',1) as MSA_START_DATE,

    MSA_MONTHLY_PERM,
    ANNUAL_BILLING_PERM,
    ANNUAL_BILLING_TEMP,
    MONTHLY_VALUE,
    RETENTION_TYPE,
    RETENTION_REASON,
    HOUSEHOLDS__C,
    TIER
FROM first_calculations