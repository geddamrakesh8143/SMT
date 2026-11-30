{%- macro get_stage_name(stage_name) -%}

{%- set stage_name -%}
{{var('xform_db')}}.{{var('xform_schema')}}.{{stage_name}}
{%- endset -%}
{{return(stage_name)}}

{%- endmacro -%}

{% macro create_temp_external_stage(bucket_name,stage_name,storage_integration_var='DBT_STORAGE_INTEGRATION') %}

    {% set location = 's3://'~bucket_name %}
    {% set query %}
    create or replace temp stage {{get_stage_name(stage_name)}}
    url = {{location}}
    storage_integration = {{env_var(storage_integration_var)}};
    {% endset %}
    {{return(query)}}

{% endmacro %}