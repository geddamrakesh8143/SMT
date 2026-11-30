{% macro export_table_to_s3_as_csv_new(location, table, file_format={}, copy_options={}) %}
    {%- set copy_into_query -%}
        copy into '{{location}}'
        from {{table}}
        storage_integration = {{ env_var("DBT_STORAGE_INTEGRATION") }}
        FILE_FORMAT = (
            TYPE=CSV
            COMPRESSION= {{file_format.get('compression','NONE')}}
            {{ '' if not file_format.get("record_delimiter") else "RECORD_DELIMITER ='{}'".format(file_format.get("record_delimiter")) }}
            {{ '' if not file_format.get("field_delimiter") else "FIELD_DELIMITER = '{}'".format(file_format.get("field_delimiter")) }}
            {{ '' if not file_format.get("escape_unenclosed_field") else "ESCAPE_UNENCLOSED_FIELD = '{}'".format(file_format.get("escape_unenclosed_field")) }}
            {{ '' if not file_format.get("field_optionally_enclosed_by") else "FIELD_OPTIONALLY_ENCLOSED_BY = '{}'".format(file_format.get("field_optionally_enclosed_by")) }}
            {{'DATE_FORMAT = '~ "'{}'".format(file_format.get('date_format')) if file_format.get('date_format') else ''}}
            {{'TIMESTAMP_FORMAT = '~ "'{}'".format(file_format.get('timestamp_format')) if file_format.get('timestamp_format') else ''}}
            {{'ESCAPE = '~ "{}".format(file_format.get('escape')) if file_format.get('escape') else ''}}
        )
        SINGLE={{copy_options.get('single_file', 'FALSE')}}
        HEADER={{copy_options.get('header', 'FALSE')}}
        OVERWRITE={{copy_options.get('overwrite', 'FALSE')}} 
        MAX_FILE_SIZE={{copy_options.get('max_file_size', 16777216)}}
    {%- endset -%}
    {{copy_into_query}}
{% endmacro %}