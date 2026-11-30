{% macro split_string(string, delimiter) %}
    {%- set parts = [] -%}
    {%- for part in string.split(delimiter) -%}
        {%- do parts.append(part) -%}
    {%- endfor -%}
    {{ return(parts) }}
{% endmacro %}
