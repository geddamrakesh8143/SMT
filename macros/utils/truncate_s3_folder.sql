{% macro truncate_s3_folder(location) %}

{% set truncate_query %}

    {{get_create_tmp_stage_query(location)}}
    REMOVE @{{get_temp_stage_name()}};

{% endset %}
{%do run_query(truncate_query) %}

{% endmacro %}