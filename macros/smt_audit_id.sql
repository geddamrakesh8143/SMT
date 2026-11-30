{#
  Run-scoped audit id SHARED across all job steps (Option B) -- the dbt equivalent of
  Matillion's single JV_AUDIT_ID per job run.

  Problem: run_started_at is constant only WITHIN one `dbt run` invocation, but this
  pipeline runs as 6 separate `dbt run` steps -- each with its own run_started_at -- so a
  naive audit id differs per step.

  Solution: the discovery step (Load_json_file_metadata, step 1) calls set_run_audit_id()
  to stamp THIS job run's id (from its run_started_at) into STG.RUN_AUDIT. Every
  LND/ODS model then reads that id via smt_audit_id(). So all rows written by one job run,
  across all 6 steps, share ONE audit id. If RUN_AUDIT is absent/empty (e.g. a model run
  standalone before discovery), smt_audit_id() falls back to its own run_started_at.
#}

{% macro set_run_audit_id() %}
  {#- Stamp this job run's audit id. Called once, at the start of the discovery step. -#}
  {% if not execute %}{% do return(none) %}{% endif %}
  {% set tbl = env_var("DBT_DOMAIN") ~ '_3RDEYE.STG' ~ var('schema_suffix', '') ~ '.RUN_AUDIT' %}
  {% do run_query(
       "create table if not exists " ~ tbl ~
       " (AUDIT_ID number(38,0), RUN_STARTED_DTM timestamp_ntz, SET_DTM timestamp_ntz)"
  ) %}
  {% set aid = run_started_at.strftime('%Y%m%d%H%M%S') %}
  {% do run_query(
       "insert into " ~ tbl ~ " (AUDIT_ID, RUN_STARTED_DTM, SET_DTM) select "
       ~ aid ~ ", '" ~ run_started_at.strftime('%Y-%m-%d %H:%M:%S') ~ "', current_timestamp()"
  ) %}
  {% do log("run audit id set: " ~ aid ~ " (shared across all steps of this job run)", info=true) %}
{% endmacro %}


{%- macro smt_audit_id() -%}
  {#- Returns the shared run audit id from RUN_AUDIT (MAX = the current run's, since the
      discovery step inserts the highest/newest id first). Falls back to this invocation's
      run_started_at if RUN_AUDIT is absent or empty. -#}
  {%- set fallback = "to_number('" ~ run_started_at.strftime('%Y%m%d%H%M%S') ~ "')" -%}
  {%- set stg_schema = 'STG' ~ (var('schema_suffix','')|upper) -%}
  {%- if not execute -%}{{ return(fallback) }}{%- endif -%}
  {%- set db = env_var("DBT_DOMAIN") ~ '_3RDEYE' -%}
  {%- set present = run_query(
       "select count(*) from " ~ db ~ ".INFORMATION_SCHEMA.TABLES "
       ~ "where table_schema = '" ~ stg_schema ~ "' and table_name = 'RUN_AUDIT'"
  ) -%}
  {%- if present and (present.rows[0][0] | int) > 0 -%}
    {%- set res = run_query("select max(AUDIT_ID) from " ~ db ~ "." ~ stg_schema ~ ".RUN_AUDIT") -%}
    {%- if res and res.rows | length > 0 and res.rows[0][0] is not none -%}
      {{ return(res.rows[0][0] | string) }}
    {%- endif -%}
  {%- endif -%}
  {{ return(fallback) }}
{%- endmacro -%}
