{% macro update_job_status() %}

    {% set job_status_code = var('job_status_code') %}
    {% set job_name = var('job_name') %}
    {% set schema_name = var('schema_name') %}

    {% set sql %}
        UPDATE {{ env_var('DBT_DOMAIN') }}_meta.{{ schema_name }}.JOB_RUN_DETAIL
        SET JOB_STATUS_CODE = '{{ job_status_code }}'
        WHERE JOB_NAME = '{{ job_name }}'
    {% endset %}

    {% do run_query(sql) %}

{% endmacro %}