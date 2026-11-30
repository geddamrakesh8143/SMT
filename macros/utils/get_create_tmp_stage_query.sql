{% macro get_create_tmp_stage_query(location) %}
    create or replace temp stage {{get_temp_stage_name()}}
    url ='{{location}}'
    storage_integration = {{env_var('DBT_STORAGE_INTEGRATION')}};
{% endmacro %}

{%- macro get_temp_stage_name() -%}
{%- set stage_name -%}
{{var('xform_db')}}.{{var('xform_schema')}}.temp_stage
{%- endset -%}
{{return(stage_name)}}
{%- endmacro -%}