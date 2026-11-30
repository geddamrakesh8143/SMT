{%- macro orch_smt37_000_fleet_report(table) -%}
    {%- set query -%}
    select TO_VARCHAR(CURRENT_DATE, 'YYYYMMDD') as CURRENT_DATE , 
            TO_VARCHAR(CURRENT_TIMESTAMP, 'YYYYMMDD_HHMI') as FORMATTED_TIME
    {%- endset -%}
    {%- set results = run_query(query) -%}
    {%- if execute -%} {%- set results_list = results.rows[0].values() -%}
    {% else %} {%- set results_list = [] -%}
    {%- endif -%}

    {%- set jv_date = results_list[0] -%}
    {%- set jv_formatted_time = results_list[1] -%}
    {%- set jv_file_name = jv_formatted_time ~ "_master_alerts.csv" -%}
    {%- set s3_location_fleet_report_pdm -%}
    s3://{{var('ev_datalake_eadm_bucket')}}/{{var('jv_s3_folder_path')}}/{{jv_date}}/{{jv_file_name}}
    {%- endset -%}
    {%- set s3_location_fleet_report_fleet_truck -%}
    s3://{{var('ev_datalake_eadm_bucket')}}/{{var('jv_s3_folder_path2')}}/{{jv_date}}/{{jv_file_name}}
    {%- endset -%}
    {%- set file_format = {
        "record_delimiter": "\\n",
        "field_delimiter": ",",
        "field_optionally_enclosed_by": '"',
    } -%}
    {%- set copy_options = {
        "single_file": "TRUE",
        "overwrite": "TRUE",
        "header": "TRUE",
    } -%}
    {% set copy_into_query %}
     {{export_fleet_table_to_s3_as_csv(s3_location_fleet_report_pdm, table, file_format, copy_options)}}
     {{export_fleet_table_to_s3_as_csv(s3_location_fleet_report_fleet_truck, table, file_format, copy_options)}}
    {% endset %}
    {{ copy_into_query }}

{% endmacro %}
