
{% macro ingest_s3_to_table(location, table,columns,truncate_table=false, file_format={}, copy_options={}) %}

    {%- set copy_into_query -%}
        {{ '' if not truncate_table else " TRUNCATE TABLE {} ;".format(table) }}
        copy into {{table}} {{ '' if not columns else "({})".format(columns) }}
        from '{{location}}'
        {{ '' if not file_format.get("files") else "Files ='{}'".format(file_format.get("files")) }}
        {{ '' if not file_format.get("pattern") else "PATTERN ='{}'".format(file_format.get("pattern")) }}
        storage_integration = {{ env_var("DBT_STORAGE_INTEGRATION") }}
        FILE_FORMAT = (
            TYPE=CSV
            COMPRESSION= {{file_format.get('compression','AUTO')}}
            {{ '' if not file_format.get("record_delimiter") else "RECORD_DELIMITER ='{}'".format(file_format.get("record_delimiter")) }}
            {{ '' if not file_format.get("field_delimiter") else "FIELD_DELIMITER = '{}'".format(file_format.get("field_delimiter")) }}
            {{ '' if not file_format.get("skip_header") else "SKIP_HEADER = {}".format(file_format.get("skip_header")) }}
            {{ '' if not file_format.get("skip_blank_lines") else "SKIP_BLANK_LINES = {}".format(file_format.get("skip_blank_lines")) }}
            {{ '' if not file_format.get("trim_space") else "TRIM_SPACE = {}".format(file_format.get("trim_space")) }}            
            {{ '' if not file_format.get("error_on_column_count_mismatch") else "ERROR_ON_COLUMN_COUNT_MISMATCH = {}".format(file_format.get("error_on_column_count_mismatch")) }}
            {{ '' if not file_format.get("replace_invalid_characters") else "REPLACE_INVALID_CHARACTERS = {}".format(file_format.get("replace_invalid_characters")) }}
            {{ '' if not file_format.get("empty_field_as_null") else "EMPTY_FIELD_AS_NULL = {}".format(file_format.get("empty_field_as_null")) }}
        )
        ON_ERROR='{{copy_options.get("on_error", "ABORT_STATEMENT")}}'
        PURGE={{copy_options.get('purge', 'FALSE')}}
        TRUNCATECOLUMNS={{copy_options.get('truncatecolumns', 'FALSE')}} 
        FORCE={{copy_options.get('force', 'FALSE')}}
    {%- endset -%}
    {{copy_into_query}}
{% endmacro %}