{% macro test_pre_hook() %}
    {{log('----------', info=true)}}
    {{log(model.config.audit_data, info=true)}}
    {{log('----------', info=true)}}
{% endmacro %}