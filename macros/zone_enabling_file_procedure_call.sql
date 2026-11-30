{% macro zone_enabling_file_procedure_call() %}
   {% set zone_names = env_var('DBT_INPUT__ZONE_NAMES') %}
   {% set zone_operation = env_var('DBT_INPUT__ZONE_OPERATION') %}
   {% set zone_param1 = env_var('DBT_CITY_BILL_ONLY_FLAG','') %}
   {% set zone_param2 = env_var('DBT_INPUT__CANCEL_CREATE_FLAG', '') %}
   {% set zone_param3 = env_var('DBT_INPUT__EXCLUDE_SUSPECT_NOT_SERVICED', '') %}
   {% set zone_param4 = env_var('DBT_INPUT__TARGET_ZONE_IDS', '') %}
   {% set zone_param5 = env_var('DBT_DOC_FLAG_INPUT', '') %}
   {% set zone_param6 = env_var('DBT_TOC_FLAG_INPUT', '') %}
   {% set zone_param7 = env_var('DBT_PIEXPCD_FLAG_INPUT', '') %}
   {% set zone_param8 = env_var('DBT_EXCPDESC_FLAG_INPUT', '') %}
   {% set zone_param9 = env_var('DBT_SCR18_MA_FLAG_INPUT', '') %}
   

   -- Now using run_query to ensure the procedure is executed
   {% set sql %}
    {% set dbt_domain = env_var("DBT_DOMAIN") %}
    CALL {{ dbt_domain }}_RESIADDRESS.ODS.ZONE_ENABLING_FILE_PROCEDURE(
       '{{ zone_names }}',
       '{{ zone_operation }}',
       '{{ zone_param1 }}',
       '{{ zone_param2 }}',
       '{{ zone_param3 }}',
       '{{ zone_param4 }}',
       '{{ zone_param5 }}',
       '{{ zone_param6 }}',
       '{{ zone_param7 }}',
       '{{ zone_param8 }}',
       '{{ zone_param9 }}'
     );
   {% endset %}

   -- Execute the SQL using run_query
   {% do run_query(sql) %}
{% endmacro %}