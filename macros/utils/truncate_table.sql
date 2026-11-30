{% macro truncate_table(table) %}
    {% set truncate_query %}
    truncate table if exists {{table}}
    {% endset %}
    {{ return(truncate_query) }}
{% endmacro %}