-- depends_on: {{ ref('smarttruck_3e_event_subscription_rdm_load_dbt') }}
-- depends_on: {{ ref('smarttruck_3e_event_subscription_dbt') }}
--   ^ MUST run after the STG model trims _RDM_LOAD down to the AE-only stream,
--     otherwise this LND table would land all rows instead of just the AE records.

{{ config(
    materialized = 'incremental',
    incremental_strategy = 'append',
    schema = 'LND' ~ var('schema_suffix', ''),
    alias = 'SMARTTRUCK_3E_EVENT_SUBSCRIPTION_RDM_LOAD'
) }}

with audit_control as (

    select
        {{ smt_audit_id() }} as AUDIT_ID,
        current_timestamp() as AUDIT_DATE

),

source_data as (

    select
        s.SRC,
        s.SUB_FOLDER,
        s.SRC:"transactionId"::string as TRANSACTIONID
    from {{ source('3rdeye_stg', 'smarttruck_3e_event_subscription_rdm_load') }} s

    {% if is_incremental() %}
    where not exists (
        select 1
        from {{ this }} t
        where t.SUB_FOLDER = s.SUB_FOLDER
          and t.TRANSACTIONID = s.SRC:"transactionId"::string
    )
    {% endif %}

),

final as (

    select
        s.SRC,
        s.SUB_FOLDER,
        a.AUDIT_ID,
        a.AUDIT_DATE,
        s.TRANSACTIONID
    from source_data s
    cross join audit_control a

)

select *
from final