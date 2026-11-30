{% macro update_job_run_detail(job_name_var, status_from, status_to) %}
Update  {{ source('meta_data_monitor', 'JOB_RUN_DETAIL') }} set 
{% if status_to|upper == 'INPROGRESS' %}
run_start_dtm = run_end_dtm ,
run_end_dtm = (select CAST(max(AUDIT_UPDATE_DTM)   as varchar)  as RUN_END_DTM FROM {{ source('3rdeye_ods', 'EVENTS') }}),
{% endif %}
JOB_STATUS_CODE = UPPER('{{status_to}}')
where UPPER(Job_Name) = UPPER('{{job_name_var}}') AND UPPER(JOB_STATUS_CODE) = UPPER('{{status_from}}')
{% endmacro %}
