{% macro export_table_to_s3_as_csv(bucket,folder,file_prefix, table,convert_to_central=false,add_timestamp_prefix=true, file_format={}, copy_options={}) %}

    {% set current_time = modules.datetime.datetime.today() %}
    {% if convert_to_central %}
        {% set from_zone = modules.pytz.timezone('UTC') %}
        {% set to_zone = modules.pytz.timezone('US/Central') %}
        {% set utc = from_zone.localize(current_time) %}
        {% set current_time = utc.astimezone(to_zone) %} 
    {% endif %}
    {% set time_stamp= '{}'.format(current_time)[0:10]~'_'~'{}'.format(current_time)[11:23]|replace(':','_') %}
    {% if add_timestamp_prefix %}
        {% set file_prefix = file_prefix+'_'+time_stamp %}
    {% endif %}
    {% set file_extension = '' if copy_options.get('single_file', true)==false else '.csv' %}
    {% set location = 's3://{}/{}/{}{}'.format(bucket,folder,file_prefix,file_extension) %}

    {% set copy_into_query %}
        copy into '{{location}}'
        from {{table}}
        storage_integration = {{ env_var("DBT_STORAGE_INTEGRATION") }}
        FILE_FORMAT = (
            TYPE=CSV
            COMPRESSION= {{file_format.get('compression','NONE')}}
            RECORD_DELIMITER='{{file_format.get("record_delimiter",'\\n')}}'
            FIELD_DELIMITER= '{{file_format.get("field_delimiter",',')}}'
            FIELD_OPTIONALLY_ENCLOSED_BY='{{file_format.get("field_optionally_enclosed",'"')}}'
            NULL_IF=('{{file_format.get('null_if','NULL')}}')
            TIMESTAMP_FORMAT='{{file_format.get('timestamp_format','AUTO')}}'
        )
        SINGLE={{copy_options.get('single_file', 'TRUE')}}
        HEADER={{copy_options.get('header', 'TRUE')}}
        OVERWRITE={{copy_options.get('overwrite', 'TRUE')}} 
        MAX_FILE_SIZE={{copy_options.get('max_file_size', 16777216)}}
    {% endset %}
    {{copy_into_query}}
{% endmacro %}