-- depends_on: {{ ref('Load_json_file_metadata') }}

{% if execute %}

  {% set stg            = env_var("DBT_DOMAIN") ~ '_3RDEYE.STG' ~ var('schema_suffix', '') %}
  {% set metadata_table = stg ~ '.JSON_FILE_METADATA' %}
  {% set delta_table    = stg ~ '.SMARTTRUCK_3E_EVENT_SUBSCRIPTION_RDM_LOAD' %}   {# this run's delta (truncate/reload) #}
  {% set buffer_table   = stg ~ '.SMARTTRUCK_3E_S3_ITM' %}                        {# persistent load-history buffer (Matillion _ITM) #}
  {% set run_marker     = run_started_at.strftime('%Y-%m-%d %H:%M:%S') %}
  {% set prune_days     = var('discover_buffer_retain_days', 30) | int %}

  {% set pending = run_query("select count(*) from " ~ metadata_table ~ " where load_status = 'PENDING'") %}
  {% set n = (pending.rows[0][0] | int) if (pending and pending.rows | length > 0) else 0 %}

  {# the delta table holds ONLY this run's new/late rows -- always start clean #}
  {% do run_query("TRUNCATE TABLE " ~ delta_table) %}

  {% if n > 0 %}
    {% do log("look-back: re-scanning " ~ n ~ " subfolder(s); COPY (no force) ingests only new/late files", info=true) %}

    {# 1. COPY new/late files into the persistent load-history buffer (re-scan is cheap:
          already-loaded files are skipped, only stragglers ingest). #}
    {% do copy_s3_subfolders(
        bucket='eadm-aws-3e-event-' ~ (env_var("DBT_AWS_DOMAIN") | lower),
        source_folder='assembly',
        metadata_table=metadata_table,
        buffer_table=buffer_table,
        run_marker=run_marker
    ) %}

    {# 2. this run's delta = the files the COPY just ingested (stamped with run_marker) #}
    {% do run_query(
        "INSERT INTO " ~ delta_table ~ " (SRC, SUB_FOLDER) " ~
        "SELECT SRC, SUB_FOLDER FROM " ~ buffer_table ~
        " WHERE LOADED_DTM = to_timestamp_ntz('" ~ run_marker ~ "')"
    ) %}
    {% set d = run_query("select count(*) from " ~ delta_table) %}
    {% do log("look-back delta: " ~ (d.rows[0][0] if d else '?') ~ " new/late row(s) this run", info=true) %}

    {# 3. prune old buffer rows -- DELETE keeps load history intact (TRUNCATE would reset it). #}
    {% do run_query(
        "DELETE FROM " ~ buffer_table ~
        " WHERE LOADED_DTM < dateadd(day, -" ~ prune_days ~ ", current_timestamp())"
    ) %}
  {% else %}
    {% do log("look-back: nothing enqueued, skipping S3 load", info=true) %}
  {% endif %}

{% endif %}

select
    SRC,
    SUB_FOLDER
from {{ source('3rdeye_stg', 'smarttruck_3e_event_subscription_rdm_load') }}
