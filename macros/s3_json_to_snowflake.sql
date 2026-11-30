{% macro s3_json_to_snowflake(
    bucket,
    folder,
    pattern,
    model,
    table,
    prior_subfolder='',
    json_column='RAW_JSON',
    file_name_column='SOURCE_FILE_NAME',
    timestamp_column='AUDIT_LOAD_DTM'
) %}

  {% set database = model.database %}
  {% set schema   = model.schema %}
  {% set url = 's3://{}/{}/'.format(bucket, folder) %}

  {% set stage_name = 'TMP_S3_JSON_STAGE_' ~ (invocation_id | replace('-', '_')) %}
  {% set stage_fqn  = database ~ '.' ~ schema ~ '.' ~ stage_name %}

  {% set create_stage_sql %}
    create or replace stage {{ stage_fqn }}
    url = '{{ url }}'
    storage_integration = {{ env_var("DBT_S3_TO_SNOWFLAKE_INT") }}
    file_format = (type = json)
  {% endset %}

  {% set insert_sql %}
    insert into {{ database }}.{{ schema }}.{{ table }}
      ({{ json_column }}, {{ file_name_column }}, {{ timestamp_column }})
    with src_files as (
      select
        t.$1 as raw_record,
        metadata$filename as src_file_name,
        regexp_substr(
          metadata$filename,
          '(\\d{8}/\\d{2})',
          1, 1, 'e', 1
        ) as subfolder
      from @{{ stage_fqn }} (
        pattern => '{{ pattern }}'
      ) t
    ),
    eligible_subfolders as (
      select distinct subfolder
      from src_files
      where subfolder is not null
        {% if prior_subfolder %}
        and subfolder > '{{ prior_subfolder }}'
        {% endif %}
      qualify row_number() over (order by subfolder desc) > 1
    )
    select
      raw_record as {{ json_column }},
      src_file_name as {{ file_name_column }},
      current_timestamp() as {{ timestamp_column }}
    from src_files
    where subfolder in (
      select subfolder
      from eligible_subfolders
    )
  {% endset %}

  {% if execute %}
    {% do run_query(create_stage_sql) %}
    {% do run_query(insert_sql) %}
  {% endif %}

{% endmacro %}