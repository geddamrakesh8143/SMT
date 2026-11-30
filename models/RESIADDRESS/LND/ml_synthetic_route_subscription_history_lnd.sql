{{
    config(
        materialized='incremental',
        unique_key=['transactionid','AUDIT_ID','AUDIT_DATE'],
        incremental_strategy='merge',
        alias='ML_SYNTHETIC_ROUTE_SUBSCRIPTION_HISTORY',
        post_hook="DELETE FROM {{ source('resiaddress_lnd', 'ML_SYNTHETIC_ROUTE_SUBSCRIPTION') }} WHERE AUDIT_DATE <= (SELECT MAX(AUDIT_DATE) FROM {{ source('resiaddress_lnd', 'ml_synthetic_route_subscription_history') }})"
    )
}}

with ML_SYNTHETIC_ROUTE_SUBSCRIPTION_LND  as (

    select *,CURRENT_TIMESTAMP() ARCHIVE_LOADTIMESTAMP
    from {{ source('resiaddress_lnd', 'ML_SYNTHETIC_ROUTE_SUBSCRIPTION') }}
     WHERE AUDIT_DATE < DATEADD('days', (SELECT ATTR_VALUE FROM {{ source('reference_ods', 'st_config_attr') }}
                            WHERE CONFIG_ID_1='ML_SYNTHETIC_ROUTE_SUBSCIPTION_ODS_HISTORY'), CURRENT_TIMESTAMP())
      AND AUDIT_DATE >= (SELECT MAX(AUDIT_DATE) FROM {{ source('resiaddress_lnd', 'ml_synthetic_route_subscription_history') }})
)
SELECT *
FROM ML_SYNTHETIC_ROUTE_SUBSCRIPTION_LND
