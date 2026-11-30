{#
  Matillion-faithful S3 load with LOAD HISTORY (Force Load = False).

  Discovery enqueues a rolling LOOK-BACK window of hourly subfolders each run. For each, this
  COPYs into a PERSISTENT buffer WITHOUT `force` -- so Snowflake's COPY load history skips
  files already loaded on a previous run and ingests only NEW / late-arriving files. That is
  exactly what Matillion did (S3 Load -> _ITM with Force Load = False), and it is what makes
  re-scanning a multi-day window BOTH cheap AND duplicate-free.

  Why we re-scan: the source keeps writing files into an hour-folder for hours after that
  folder's timestamp (truck connectivity + upstream processing lag). The old forward-only
  mark read each folder once and stranded every file that landed afterward. Re-scanning the
  window each run, with load history skipping the already-loaded files, catches the stragglers.

  Buffer <buffer_table> (SRC VARIANT, SUB_FOLDER VARCHAR, LOADED_DTM TIMESTAMP_NTZ):
    * NEVER truncated -- TRUNCATE resets COPY load history and would re-ingest everything.
    * Created here via CREATE TABLE IF NOT EXISTS, deliberately OUTSIDE dbt's materialization
      so `--full-refresh` cannot drop it and wipe the load history.
    * Newly-loaded rows are stamped LOADED_DTM = <run_marker> (this run's started_at) so the
      caller can pull just this run's delta. Prune old rows with DELETE (NOT truncate --
      DELETE leaves load history intact).

  For each PENDING subfolder (YYYYMMDD/HH):
      COPY INTO <buffer> (SRC, SUB_FOLDER, LOADED_DTM)
      FROM (select $1, '<sf>', to_timestamp_ntz('<run_marker>') from @stage/assembly/<sf>/)
      PATTERN='.*[.]json'  ON_ERROR='ABORT_STATEMENT'      -- NO force
#}
{% macro copy_s3_subfolders(bucket, source_folder, metadata_table, buffer_table, run_marker,
                            json_column='SRC', subfolder_column='SUB_FOLDER') %}

  {% if not execute %}{% do return(none) %}{% endif %}

  {# persistent load-history buffer -- create once, NEVER truncate #}
  {% do run_query(
       "create table if not exists " ~ buffer_table ~ " (" ~
       json_column ~ " variant, " ~ subfolder_column ~ " varchar, loaded_dtm timestamp_ntz)"
  ) %}

  {# stage points at the bucket root; the same root every run keeps file paths stable so
     load history matches across runs (load history is keyed on the file path + etag). #}
  {% set stage_name = 'TMP_S3_JSON_STAGE_' ~ (invocation_id | replace('-', '_')) %}
  {% set stage_fqn  = env_var("DBT_DOMAIN") ~ '_3RDEYE.STG' ~ var('schema_suffix', '') ~ '.' ~ stage_name %}

  {% do run_query(
       "create or replace temporary stage " ~ stage_fqn ~
       " url = 's3://" ~ bucket ~ "/'" ~
       " storage_integration = " ~ env_var("DBT_S3_TO_SNOWFLAKE_INT") ~
       " file_format = (type = json)"
  ) %}

  {% set subs_res = run_query(
       "select subfolder from " ~ metadata_table ~
       " where load_status = 'PENDING' order by subfolder"
  ) %}

  {% if subs_res and subs_res.rows | length > 0 %}
    {% for row in subs_res.rows %}
      {% set sf = row[0] %}

      {# NO force: load history ingests only files not already loaded into the buffer. A
         fully-loaded folder is a near-free metadata check; a folder with late arrivals loads
         just the new files. #}
      {% set copy_sql %}
        copy into {{ buffer_table }} ({{ json_column }}, {{ subfolder_column }}, loaded_dtm)
        from (
          select t.$1, '{{ sf }}', to_timestamp_ntz('{{ run_marker }}')
          from @{{ stage_fqn }}/{{ source_folder }}/{{ sf }}/ t
        )
        pattern = '.*[.]json'
        on_error = 'abort_statement'
      {% endset %}

      {% do run_query(copy_sql) %}
      {% do run_query(
           "update " ~ metadata_table ~
           " set load_status = 'LOADED', loaded_dtm = current_timestamp() " ~
           " where subfolder = '" ~ sf ~ "'"
      ) %}
    {% endfor %}
    {% do log("look-back COPY complete over " ~ (subs_res.rows | length)
              ~ " subfolder(s); load history ingested only new/late files", info=true) %}
  {% endif %}

{% endmacro %}
