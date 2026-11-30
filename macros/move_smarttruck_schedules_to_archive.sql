{% macro move_smarttruck_schedules_to_archive() %}

{%- set location = 's3://'~var('smart_3rdeye_bkt') -%}
{%- set query -%}
    {{get_create_tmp_stage_query(location)}}

    COPY FILES INTO @{{get_temp_stage_name()}}/stops_schedules_archive/ FROM @{{get_temp_stage_name()}}/schedule/;
{%- endset -%}
{{return(query)}}
{% endmacro %}
