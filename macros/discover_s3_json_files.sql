{% macro discover_s3_json_files(
    bucket,
    folder,
    pattern,
    control_table
) %}

  {% set url = 's3://{}/{}/'.format(bucket, folder) %}
  {% set stage_name = 'TMP_S3_JSON_STAGE_' ~ (invocation_id | replace('-', '_')) %}
  {% set stage_fqn = env_var("DBT_DOMAIN") ~ '_3RDEYE.STG' ~ var('schema_suffix', '') ~ '.' ~ stage_name %}

  {% set create_stage_sql %}
    create or replace temporary stage {{ stage_fqn }}
    url = '{{ url }}'
    storage_integration = {{ env_var("DBT_S3_TO_SNOWFLAKE_INT") }}
    file_format = (type = json)
  {% endset %}

  {% set insert_metadata_sql %}
    insert into {{ control_table }}
    (
      file_path,
      file_name,
      subfolder,
      discovered_dtm,
      load_status
    )
    select distinct
      metadata$filename as file_path,
      regexp_substr(metadata$filename, '[^/]+$') as file_name,
      regexp_substr(metadata$filename, '\\d{8}/\\d{2}') as subfolder,
      current_timestamp() as discovered_dtm,
      'PENDING' as load_status
    from @{{ stage_fqn }} (pattern => '{{ pattern }}') t
    where metadata$filename is not null
      and not exists (
        select 1
        from {{ control_table }} c
        where c.file_path = metadata$filename
      )
  {% endset %}

  {% if execute %}
    {% do run_query(create_stage_sql) %}
    {% do run_query(insert_metadata_sql) %}
  {% endif %}

{% endmacro %}