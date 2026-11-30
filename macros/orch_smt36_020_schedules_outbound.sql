{% macro get_anonymus_js_stored_procedure_sql(query_res_sclr_query,prepare_added_schedules_query,prepare_error_schedules ) %}
    {% set query %}
        WITH orch_smt36_020_schedules_outbound_proc AS PROCEDURE ()
        RETURNS VARCHAR
        LANGUAGE javascript
        AS
        $$
        try {
        
        var statement1 = snowflake.createStatement( { sqlText:
            `{{create_temp_external_stage(var('smart_3rdeye_bkt'), 'copy_files_smart_3rdeye_bkt_stg','DBT_STORAGE_INTEGRATION')}}`
            } );
        var result1 = statement1.execute();

        var statement1 = snowflake.createStatement( { sqlText:
            `{{create_temp_external_stage(var('ev_smt_s3_bucket'), 'copy_files_ev_smt_s3_bucket_stg', 'DBT_STORAGE_INTEGRATION_OPS')}}`
            } );
        var result1 = statement1.execute();

        var statement1 = snowflake.createStatement( { sqlText:
            `{{query_res_sclr_query}}`
            } );
        var result1 = statement1.execute();
        result1.next();
        var add_folder  = result1.getColumnValue(1);
        var del_folder  = result1.getColumnValue(2);
        var add_fileName  = result1.getColumnValue(3);
        var del_fileName  = result1.getColumnValue(4);
        var add_file_prefix = add_folder+add_fileName+'.json'
        var del_file_prefix = del_folder+del_fileName+'.csv'

        var statement1 = snowflake.createStatement( { sqlText:
            `{{prepare_added_schedules_query}}`
            } );
        statement1.execute();
        var statement1 = snowflake.createStatement({
                sqlText: `{{s3_unload_added_schedules()}}`
                }
                );
        statement1.execute();
        var statement1 = snowflake.createStatement({
                sqlText: `{{prepare_error_schedules}}`
                }
                );
        statement1.execute(); 

        var statement1 = snowflake.createStatement({
                sqlText: `{{s3_unload_error_schedules()}}`
                }
                );
        statement1.execute();

        var statement1 = snowflake.createStatement({
                sqlText: `COPY FILES INTO @{{ get_stage_name('copy_files_ev_smt_s3_bucket_stg')}}/outbound/${add_folder} FROM @{{ get_stage_name('copy_files_smart_3rdeye_bkt_stg')}}/${add_folder}`
                }
                );
        statement1.execute();

        var statement1 = snowflake.createStatement({
                sqlText: `COPY FILES INTO @{{ get_stage_name('copy_files_ev_smt_s3_bucket_stg')}}/outbound/${del_folder} FROM @{{ get_stage_name('copy_files_smart_3rdeye_bkt_stg')}}/${del_folder}`
                }
                );
        statement1.execute();


            } 
        catch(err) {
            return err + 'QUERY ID: ' + statement1.getQueryId() ;
        }
        return 'Succeeded';
        $$
        CALL orch_smt36_020_schedules_outbound_proc();

    {% endset %}
    {{ return(query) }}
{% endmacro %}

{% macro orch_smt36_020_schedules_outbound() %}

    {% set sql_statement %}
    select SITE_ID as JV_SITE_ID, COLLECTION as JV_LOB from {{this}}
    {% endset %}

    {%- set results = run_query(sql_statement) -%}
    {%- if execute -%}
        {% set results_list = results.rows.values() %}
    {%- else -%}
        {% set results_list = [] %}
    {%- endif -%}
    {% set has_error = namespace(error=false) %}
    {{log('--------------------')}}
    {{log('No.Of Iterations Generated : '~results_list|length)}}
    {{log('--------------------')}}
    {% for record in results_list %}
        {% set jv_site_id = record[0] %}
        {% set jv_lob = record[1] %}
        {% set query_res_sclr = query_res_sclr_form_namings(jv_site_id,jv_lob) %}
        {% set prepare_added_schedules = trans_smt36_040_prepare_added_schedules(jv_site_id,jv_lob) %}
        {% set prepare_error_schedules = trans_smt36_050_prepare_error_schedules(jv_site_id,jv_lob) %}
        {% set sp_sql = get_anonymus_js_stored_procedure_sql(query_res_sclr,prepare_added_schedules,prepare_error_schedules) %}
        {{log('Executing The query: '~ final_query )}}
        {% set result = run_query(sp_sql) %}
        {% if execute %}
            {% set status = result[0].values()[0] %}
            {% if status != 'Succeeded' %}
                {{log('Failed to Execute the Query with error: {}'.format(status), info=true)}}
                {% set has_error.error = true %}
            {% endif %}
        {% endif %}
    {% endfor %}

    {% if has_error.error %}
        {{ exceptions.raise_compiler_error("Job Failed") }}
    {% endif %}

    {{return('Select 1;')}}

{% endmacro %}

{% macro query_res_sclr_form_namings(jv_site_id, jv_lob) %}

    {%set query %}
    select 
'schedule/'||'{{jv_site_id}}'||'/add/'    as add_folder, 
'schedule/'||'{{jv_site_id}}'||'/error/' as del_folder, 
iff('{{jv_lob}}'='RESIDENTIAL', 'schdl_add_'||'{{jv_site_id}}'||'_resi_'||TO_VARCHAR(CURRENT_TIMESTAMP, 'YYYY_MM_DD_HH12_mi_PM'),'schdl_add_'||'{{jv_site_id}}'||'_'||TO_VARCHAR(CURRENT_TIMESTAMP, 'YYYY_MM_DD_HH12_mi_PM')) as add_fileName,
iff('{{jv_lob}}'='RESIDENTIAL', 'schdl_err_'||'{{jv_site_id}}'||'_resi_'||TO_VARCHAR(CURRENT_TIMESTAMP, 'YYYY_MM_DD_HH12_mi_PM'),'schdl_err_'||'{{jv_site_id}}'||'_'||TO_VARCHAR(CURRENT_TIMESTAMP, 'YYYY_MM_DD_HH12_mi_PM')) as del_fileName
    {% endset %}

    {{return(query)}}
    
{% endmacro %}

{% macro trans_smt36_040_prepare_added_schedules(jv_site_id, jv_lob) %}

{% set query %}

create or replace view {{var('3rdeye_database')}}.{{var('ods_schema')}}.smart_truck_outbound_added_schedules as 
select
case when LOWER(COLLECTION)='residential' then 
'{"schedule": {'||
'"id": "'|| SCHEDULE_ID || '",' ||
'"tenantName": "Waste Management",' ||
'"collectTime": {'|| '"startDateAndTime": "' || TO_VARCHAR(START_DATETIME, 'YYYY-MM-DD HH24:MI:SS') || '"' || '},' ||
'"divisions": ' || TO_VARCHAR(ARRAY_AGG(DISTINCT CUSTOMER_SITE_ID)) || ',' ||
'"vin": "' || VIN || '",' ||
'"statusUrl": "",' ||
'"divisionName": "'|| SITE_ID || '"},' ||
'"route": {'||
'"id": "'|| ROUTEID || '",' ||
'"name": "'|| TRUCKID || '",' ||
'"collectType": "'|| LOWER(COLLECTION) || '",' ||
'"parcelMatching": true,' ||
'"materialCategory": "'|| MATERIALCATEGORY || '"},' ||
'"addOnModify": true}'
WHEN LOWER(COLLECTION)='commercial' THEN 
'{"schedule": {'||
'"id": "'|| SCHEDULE_ID || '",' ||
'"tenantName": "Waste Management",' ||
'"collectTime": {'|| '"startDateAndTime": "' || TO_VARCHAR(START_DATETIME, 'YYYY-MM-DD HH24:MI:SS') || '"' || '},' ||
'"divisions": ' || TO_VARCHAR(ARRAY_AGG(DISTINCT CUSTOMER_SITE_ID)) || ',' ||
'"vin": "' || VIN || '",' ||
'"statusUrl": "",' ||
'"divisionName": "'|| SITE_ID || '"},' ||
'"route": {'||
'"id": "'|| ROUTEID || '",' ||
'"name": "'|| TRUCKID || '",' ||
'"collectType": "'|| LOWER(COLLECTION) || '",' ||
'"parcelMatching": true,' ||
'"materialCategory": "'|| MATERIALCATEGORY || '"},' ||
'"addOnModify": true,' ||
'"type": "StopIdList",' ||
'"stopIdList": ' || TO_VARCHAR(ARRAY_AGG(DISTINCT STOPID)) || '}' 
END
as content from {{ref('outbound_st_schedule')}} where REJECT_FLG = 'N' and SITE_ID='{{jv_site_id}}' and COLLECTION = '{{jv_lob}}' 
group by SCHEDULE_ID,START_DATETIME,VIN,SITE_ID,ROUTEID,TRUCKID,COLLECTION,MATERIALCATEGORY
{% endset %}

{{return(query)}}

{% endmacro %}

{% macro trans_smt36_050_prepare_error_schedules(jv_site_id, jv_lob) %}

create or replace view {{var('3rdeye_database')}}.{{var('ods_schema')}}.smart_truck_outbound_error_schedules as 
select
'"' || SCHEDULE_ID|| '"' as "#SCHEDULE_ID",
'"' ||SITE_ID|| '"' as "SITE_ID",
'"' ||TO_VARCHAR(START_DATETIME, 'YYYY-MM-DD HH24:MI:SS')|| '"' as "START_DATETIME",
'"' ||VIN|| '"' as "VIN",
'"' ||ROUTEID|| '"' as "ROUTEID",
'"' ||TRUCKID|| '"' as "TRUCKID",
'"' ||LOWER(COLLECTION)|| '"' as "COLLEACTION",
'"' ||MATERIALCATEGORY|| '"' as "MATERIALCATEGORY",
'"' ||STOPID|| '"' as "STOPID"
from {{ref('outbound_st_schedule')}} where REJECT_FLG = 'Y' and SITE_ID='{{jv_site_id}}' and COLLECTION = '{{jv_lob}}'

{% endmacro %}


{% macro s3_unload_added_schedules() %}

    {% set location = 's3://'~var('smart_3rdeye_bkt')~'/${add_file_prefix}' %}
    {% set table = var('3rdeye_database')~'.'~var('ods_schema')~'.'~'smart_truck_outbound_added_schedules' %}
    {% set file_format = {'field_delimiter': '~~', 'escape': 'None'} %}
    {% set copy_options = {'overwrite': 'TRUE', 'single_file': 'TRUE', 'max_file_size': 4600000000} %}
    {% set query = export_table_to_s3_as_csv_new(location,table,file_format,copy_options) %}
    {{return(query)}}

{% endmacro %}

{% macro s3_unload_error_schedules() %}

    {% set location = 's3://'~var('smart_3rdeye_bkt')~'/${del_file_prefix}' %}
    {% set table = var('3rdeye_database')~'.'~var('ods_schema')~'.'~'smart_truck_outbound_error_schedules' %}
    {% set file_format = {'field_delimiter': ','} %}
    {% set copy_options = {'overwrite': 'TRUE', 'single_file': 'TRUE', 'header': 'TRUE', 'max_file_size': 2600000000} %}
    {% set query = export_table_to_s3_as_csv_new(location,table,file_format,copy_options) %}
    {{return(query)}}

{% endmacro %}

