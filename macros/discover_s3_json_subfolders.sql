{#
  Batched, faster variant of discover_s3_json_files for the hourly forward-scan.

  Speed notes (Snowflake has no row indexes, so "fastness" here means):
    1. ONE shared temp stage for the whole run instead of a create-or-replace-stage
       per hour  -> scanning N hourly subfolders costs 1 stage DDL, not N.
    2. Each subfolder is a SCOPED select (@stage/root/YYYYMMDD/HH/) so Snowflake only
       lists that hour's prefix -- already-processed hours are never re-listed.
    3. Optional one-time SEARCH OPTIMIZATION on file_path (equality) accelerates the
       `not exists (... where c.file_path = ...)` dedup as the control table grows.
       Enable once with:  --vars '{discover_enable_search_optimization: true}'
       (costs credits/storage; leave off for small control tables.)
#}

{% macro discover_s3_json_subfolders(
    bucket,
    folder_root,
    subfolders,
    control_table,
    json_pattern='.*\\.json'
) %}

  {% if not execute %}{% do return(none) %}{% endif %}
  {% if subfolders is none or subfolders | length == 0 %}{% do return(none) %}{% endif %}

  {% set stage_name = 'TMP_S3_JSON_STAGE_' ~ (invocation_id | replace('-', '_')) %}
  {% set stage_fqn = env_var("DBT_DOMAIN") ~ '_3RDEYE.STG' ~ var('schema_suffix', '') ~ '.' ~ stage_name %}

  {% set create_stage_sql %}
    create or replace temporary stage {{ stage_fqn }}
    url = 's3://{{ bucket }}/'
    storage_integration = {{ env_var("DBT_S3_TO_SNOWFLAKE_INT") }}
    file_format = (type = json)
  {% endset %}
  {% do run_query(create_stage_sql) %}

  {# one-time opt-in: speed the dedup existence check on a large control table #}
  {% if var('discover_enable_search_optimization', false) %}
    {% do run_query(
         "alter table " ~ control_table ~
         " add search optimization on equality(file_path)"
    ) %}
  {% endif %}

  {% for sf in subfolders %}
    {% set insert_sql %}
      insert into {{ control_table }}
        (file_path, file_name, subfolder, discovered_dtm, load_status)
      select distinct
        metadata$filename                                as file_path,
        regexp_substr(metadata$filename, '[^/]+$')       as file_name,
        regexp_substr(metadata$filename, '\\d{8}/\\d{2}') as subfolder,
        current_timestamp()                              as discovered_dtm,
        'PENDING'                                        as load_status
      from @{{ stage_fqn }}/{{ folder_root }}/{{ sf }}/ (pattern => '{{ json_pattern }}') t
      where metadata$filename is not null
        and not exists (
          select 1 from {{ control_table }} c
          where c.file_path = metadata$filename
        )
    {% endset %}
    {% do run_query(insert_sql) %}
  {% endfor %}

{% endmacro %}