-- depends_on: {{ ref('smarttruck_3e_event_subscription_dbt') }}

{{ config(
    materialized = 'incremental',
    incremental_strategy = 'append',
    schema = 'LND' ~ var('schema_suffix', ''),
    alias = 'SMARTTRUCK_3E_EVENT_SUBSCRIPTION'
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
	from {{ source('3rdeye_stg', 'SMARTTRUCK_3E_EVENT_SUBSCRIPTION') }} s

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