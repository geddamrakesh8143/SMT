{% macro check_update_job_status(job_name, job_staus) %}

{% set query %}
Select 
   NVL(JOB_STATUS_CODE,'') as JOB_STATUS_CODE
 , NVL(CAST(RUN_START_DTM as varchar), '') as RUN_START_DTM
 , NVL(CAST(RUN_END_DTM   as varchar), '') as RUN_END_DTM
from {{ source('meta_data_monitor', 'JOB_RUN_DETAIL') }}
where JOB_NAME = '{{job_name}}'
{% endset %}

{% set results = run_query(query) %}
{% if execute %}
{% set status = results.columns[0].values()[0] %}
{% else %}
{% set status = '' %}
{% endif %}

{% if status == job_staus %}
    {{ exceptions.raise_compiler_error("The previous execution of the job did not complete successfully.") }}
{% else %}
  {% set query %}
  update  {{ source('meta_data_monitor', 'JOB_RUN_DETAIL') }}
    set JOB_STATUS_CODE='{{job_staus}}'
    where JOB_NAME='{{job_name}}'
  {% endset  %}
  {% do run_query(query) %}
{% endif %}

{% endmacro %}