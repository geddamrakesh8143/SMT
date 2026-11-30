{{
    config(
        materialized='incremental',
        incremental_strategy='append',
        schema='ODS' ~ var('schema_suffix', ''),
        alias='AUDIT_ROW_COUNTS',
        tags=['SMARTTRUCK_ODS_EVENTS']
    )
}}

{#
  Row-count reconciliation log -- dbt equivalent of Matillion ORCH_____04 (counts 0/1).

  Appends one snapshot row per target table per run, keyed by the run-scoped AUDIT_ID
  (smt_audit_id). ROW_DELTA = this run's count minus the most recent prior snapshot for
  the same table, so you can see rows added per run without separate before/after passes.

  Uses ref() for dbt-built tables so this model always runs AFTER them; source() for
  the STG raw table (which dbt loads via run_query, not a ref-able model). If a table
  in the list does not exist in an environment, remove its row here.

  NOTE: SMARTTRUCK_3E_EVENT_SUBSCRIPTION_ITM is intentionally NOT counted -- Matillion
  truncate+loads it but nothing consumes it (dead-end load), so dbt does not build it.

  Inspect per-run deltas:
    select AUDIT_ID, TABLE_NAME, ROW_COUNT, ROW_DELTA, CAPTURED_DTM
    from {{ this }}
    order by AUDIT_ID desc, TABLE_NAME;
#}

{% set count_targets = [
    ('STG.SMARTTRUCK_3E_EVENT_SUBSCRIPTION',     source('3rdeye_stg', 'SMARTTRUCK_3E_EVENT_SUBSCRIPTION')),
    ('LND.SMARTTRUCK_3E_EVENT_SUBSCRIPTION',     ref('smarttruck_3e_event_subscription')),
    ('ODS.EVENTS',                     ref('EVENTS_LOAD')),
    ('ODS.EVENTS_MEDIA',               ref('EVENTS_MEDIA_LOAD')),
    ('ODS.REVIEWED_EVENTS',            ref('REVIEWED_EVENTS_LOAD')),
    ('ODS.EVENTS_ASSOCIATION_SCORE',   ref('EVENTS_ASSOCIATION_SCORE_LOAD')),
    ('ODS.SLVT_ASSOCIATED_EVENTS',     ref('SLVT_ASSOCIATED_EVENTS_LOAD')),
    ('ODS.EXTERNAL_EVENT_ASSOCIATION', ref('EXTERNAL_EVENT_ASSOCIATION_LOAD'))
] %}

with snapshot as (
{% for tname, rel in count_targets %}
    select
        {{ smt_audit_id() }}             as AUDIT_ID,
        '{{ tname }}'                    as TABLE_NAME,
        (select count(*) from {{ rel }}) as ROW_COUNT,
        current_timestamp()              as CAPTURED_DTM
{% if not loop.last %}    union all{% endif %}
{% endfor %}
),

prior as (
{% if is_incremental() %}
    select
        TABLE_NAME,
        ROW_COUNT as PREV_ROW_COUNT
    from {{ this }}
    qualify row_number() over (partition by TABLE_NAME order by AUDIT_ID desc, CAPTURED_DTM desc) = 1
{% else %}
    select
        cast(null as varchar) as TABLE_NAME,
        cast(null as number)  as PREV_ROW_COUNT
    where 1 = 0
{% endif %}
)

select
    s.AUDIT_ID,
    s.TABLE_NAME,
    s.ROW_COUNT,
    s.ROW_COUNT - coalesce(p.PREV_ROW_COUNT, 0) as ROW_DELTA,
    s.CAPTURED_DTM
from snapshot s
left join prior p
    on s.TABLE_NAME = p.TABLE_NAME