-- depends_on: {{ ref('smarttruck_3e_event_subscription_rdm_load_dbt') }}

{% if execute %}

  {% set target_tbl = env_var("DBT_DOMAIN") ~ '_3RDEYE.STG' ~ var('schema_suffix', '') ~ '.SMARTTRUCK_3E_EVENT_SUBSCRIPTION' %}
  {% set load_tbl   = env_var("DBT_DOMAIN") ~ '_3RDEYE.STG' ~ var('schema_suffix', '') ~ '.SMARTTRUCK_3E_EVENT_SUBSCRIPTION_RDM_LOAD' %}

  {% do run_query("TRUNCATE TABLE " ~ target_tbl) %}

  {% do run_query(
      "INSERT INTO " ~ target_tbl ~ " (SRC, SUB_FOLDER) " ~
      "SELECT SRC, SUB_FOLDER FROM " ~ load_tbl
  ) %}

  {% do run_query(
      "DELETE FROM " ~ target_tbl ~ " " ~
      "WHERE SRC LIKE '%updatedBy\":\"AE\"%'"
  ) %}

  {# Matillion parity: the pipeline SPLITS each folder's files into two streams --
     non-AE -> SMARTTRUCK_3E_EVENT_SUBSCRIPTION (copied above), AE -> _RDM_LOAD.
     _RDM_LOAD is the S3 landing zone, so it currently holds BOTH; drop the non-AE rows
     now that they are safely in the main table, leaving _RDM_LOAD as the AE stream only
     (matches Matillion, where _RDM_LOAD contains only updatedBy="AE" records). #}
  {% do run_query(
      "DELETE FROM " ~ load_tbl ~ " " ~
      "WHERE SRC NOT LIKE '%updatedBy\":\"AE\"%'"
  ) %}

{% endif %}

select
    SRC,
    SUB_FOLDER
from {{ env_var("DBT_DOMAIN") }}_3RDEYE.STG{{ var('schema_suffix', '') }}.SMARTTRUCK_3E_EVENT_SUBSCRIPTION