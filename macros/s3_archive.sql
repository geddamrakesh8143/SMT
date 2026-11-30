{% macro s3_archive(archive_path, source_path) %}
 
{%- set location = 's3://'~var('ssot_bucket') -%}
{%- set query -%}
    {{get_create_tmp_stage_query(location)}}
 
    -- Step 1: Copy files to archive folder
    COPY FILES INTO @{{get_temp_stage_name()}}/{{archive_path}}
    FROM @{{get_temp_stage_name()}}/{{source_path}};
 
    -- Step 2: Remove files from original folder
    REMOVE @{{get_temp_stage_name()}}/{{source_path}};
{%- endset -%}
 
{{return(query)}}
{% endmacro %}