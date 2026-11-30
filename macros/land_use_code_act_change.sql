{% macro land_use_code_act_change() -%}

    {% set UPDATE %}

UPDATE {{ source('reference_ods', 'dim_customer_land_use_code_config') }} SET ACTION = CASE WHEN action = 'exclude' then 'include'
else 'exclude' end
    {% endset %}
    {{ run_query(UPDATE) }}
{% endmacro %}
