{% macro get_audit_id() %}
{%- if execute %}
    {% set query %}
        select  
        {{source('meta_public','seq_mat_load_log')}} id
        , TO_TIMESTAMP_NTZ(current_timestamp) ts
        , TO_VARCHAR(current_timestamp, 'yyyymmdd' ) sf
        from dual
    {%endset %}
    {% set jv_audit_id = run_query(query).columns[0].values()[0] %}
{% else %}
    {%set jv_audit_id = ''%}
{% endif -%}
{{return(jv_audit_id)}}
{% endmacro %}