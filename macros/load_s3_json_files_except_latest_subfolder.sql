{% macro load_s3_json_files_except_latest_subfolder(
    bucket,
    metadata_table,
    target_table,
    json_column='SRC',
    subfolder_column='SUB_FOLDER'
) %}

  {% set stage_name = 'TMP_S3_JSON_STAGE_' ~ (invocation_id | replace('-', '_')) %}
  {% set stage_fqn = env_var("DBT_DOMAIN") ~ '_3RDEYE.STG' ~ var('schema_suffix', '') ~ '.' ~ stage_name %}
  {% set url = 's3://{}/'.format(bucket) %}

  {% set create_stage_sql %}
    create or replace temporary stage {{ stage_fqn }}
    url = '{{ url }}'
    storage_integration = {{ env_var('DBT_S3_TO_SNOWFLAKE_INT') }}
    file_format = (type = json)
  {% endset %}

  {% set eligible_files_sql %}
  with pending_summary as (
    select max(subfolder) as max_subfolder
    from {{ metadata_table }}
    where load_status = 'PENDING'
  )
  select
    file_path,
    subfolder
  from {{ metadata_table }}
  where load_status = 'PENDING'
    -- Matillion parity (del oList[-1]): ALWAYS drop the newest folder, no exceptions.
    -- Loads only folders strictly before the latest pending subfolder.
    and subfolder < (select max_subfolder from pending_summary)
  order by subfolder, file_path
{% endset %}

  {% if execute %}
    {% do run_query(create_stage_sql) %}
    {% set results = run_query(eligible_files_sql) %}

    {% if results and results.rows|length > 0 %}
      {% for row in results.rows %}
        {% set file_path = row[0] %}
        {% set subfolder = row[1] %}

        {% set mark_in_progress_sql %}
          update {{ metadata_table }}
          set load_status = 'IN_PROGRESS'
          where file_path = '{{ file_path }}'
            and load_status = 'PENDING'
        {% endset %}

        {% set insert_sql %}
          insert into {{ target_table }}
          (
            {{ json_column }},
            {{ subfolder_column }}
          )
          select
            t.$1 as {{ json_column }},
            '{{ subfolder }}' as {{ subfolder_column }}
          from @{{ stage_fqn }}/{{ file_path }} t
        {% endset %}

        {% set mark_loaded_sql %}
          update {{ metadata_table }}
          set load_status = 'LOADED',
              loaded_dtm = current_timestamp(),
              error_message = null
          where file_path = '{{ file_path }}'
        {% endset %}

        {% do run_query(mark_in_progress_sql) %}
        {% do run_query(insert_sql) %}
        {% do run_query(mark_loaded_sql) %}
      {% endfor %}
    {% endif %}
  {% endif %}

{% endmacro %}


{% macro eligible_subfolder_count(metadata_table) %}
  {#-
    Returns how many subfolders are eligible to ingest this run -- the dbt
    equivalent of Matillion's JV_SUBFOLDER_COUNT_01, used for the early-exit gate.
    Matches load_s3_json_files_except_latest_subfolder: all PENDING subfolders
    STRICTLY BEFORE the newest (Matillion parity -- the newest is always dropped).
  -#}
  {% if not execute %}{{ return(0) }}{% endif %}
  {% set sql %}
    with pending as (
      select
        subfolder,
        max(subfolder) over () as max_sf
      from {{ metadata_table }}
      where load_status = 'PENDING'
        and subfolder is not null
    )
    select count(distinct subfolder)
    from pending
    -- Matillion parity (del oList[-1]): count only folders strictly before the newest.
    where subfolder < max_sf
  {% endset %}
  {% set res = run_query(sql) %}
  {% if res and res.rows | length > 0 and res.rows[0][0] is not none %}
    {{ return(res.rows[0][0]) }}
  {% endif %}
  {{ return(0) }}
{% endmacro %}