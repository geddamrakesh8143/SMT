{% macro get_anonymus_js_stored_procedure_sql_stops_outbound_delete(
    query_res_sclr_query_delete,
    prepare_deleted_stops
) %}
    {% set query %}
        WITH orch_smt36_020_schedules_outbound_delete_proc AS PROCEDURE ()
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
            `{{create_temp_external_stage(var('ev_smt_s3_bucket'), 'copy_files_ev_smt_s3_bucket_stg','DBT_STORAGE_INTEGRATION_OPS')}}`
            } );
        var result1 = statement1.execute();

        var statement1 = snowflake.createStatement( { sqlText:
            `{{query_res_sclr_query_delete}}`
            } );
        var result1 = statement1.execute();
        result1.next();
        var del_folder  = result1.getColumnValue(1);
        var del_fileName  = result1.getColumnValue(2);
        var del_file_prefix = del_folder+del_fileName+'.json'

        var statement1 = snowflake.createStatement( { sqlText:
            `{{prepare_deleted_stops}}`
            } );
        statement1.execute();
        var statement1 = snowflake.createStatement({
                sqlText: `{{get_copy_into_query('del_file_prefix','smart_truck_outbound_deleted_stops')}}`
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
        CALL orch_smt36_020_schedules_outbound_delete_proc();

    {% endset %}
    {{ return(query) }}
{% endmacro %}

{% macro orch_smt36_000_stops_outbound_delete() %}

    {% set sql_statement %}
    select DISTINCT SITE_ID as JV_SITE_ID, LOB as JV_LOB from {{ source('3rdeye_stg', 'outbound_st_customer_stop') }}
    where IUD_ACTION = 'DELETE'
    {% endset %}

    {%- set results = run_query(sql_statement) -%}
    {%- if execute -%} {% set results_list = results.rows.values() %}
    {%- else -%} {% set results_list = [] %}
    {%- endif -%}
    {% set has_error = namespace(error=false) %}
    {{ log("--------------------") }}
    {{ log("Delete Process - No.Of Iterations Generated : " ~ results_list | length) }}
    {{ log("--------------------") }}
    {% for record in results_list %}
        {% set jv_site_id = record[0] %}
        {% set jv_lob = record[1] %}
        {{log('DELETE - jv_site_id: '~jv_site_id)}}
        {{log('DELETE - jv_lob: '~jv_lob)}}
        {{ log("--------------------") }}
        {% set query_res_sclr_delete = query_res_sclr_form_namings_stops_outbound_delete(
            jv_site_id, jv_lob
        ) %}
        {% set prepare_deleted_stops = trans_smt36_060_prepare_deleted_stop(
            jv_site_id, jv_lob
        ) %}

        {% set sp_sql = get_anonymus_js_stored_procedure_sql_stops_outbound_delete(
            query_res_sclr_delete,
            prepare_deleted_stops
        ) %}
        {{ log("Executing Delete query: " ~ sp_sql) }}
        {% set result = run_query(sp_sql) %}
        {% if execute %}
            {% set status = result[0].values()[0] %}
            {% if status != "Succeeded" %}
                {{
                    log(
                        "Failed to Execute Delete Query with error: {}".format(status),
                        info=true,
                    )
                }}
                {% set has_error.error = true %}
            {% endif %}
        {% endif %}
    {% endfor %}

    {% if has_error.error %}
        {{ exceptions.raise_compiler_error("Delete Job Failed") }}
    {% endif %}

    {{ return("Select 1;") }}

{% endmacro %}

{% macro query_res_sclr_form_namings_stops_outbound_delete(jv_site_id, jv_lob) %}

    {% set query %}
select 
'stops/'||'{{jv_site_id}}'||'/delete/' as del_folder,
iff('{{jv_lob}}'='R', 'stops_del_'||'{{jv_site_id}}'||'_resi_'||TO_VARCHAR(CURRENT_TIMESTAMP, 'YYYY_MM_DD_HH12_mi_PM'),'stops_del_'||'{{jv_site_id}}'||'_'||TO_VARCHAR(CURRENT_TIMESTAMP, 'YYYY_MM_DD_HH12_mi_PM')) as del_fileName
    {% endset %}

    {{ return(query) }}

{% endmacro %}

{% macro trans_smt36_060_prepare_deleted_stop(jv_site_id, jv_lob) %}

    {% set query %}

create or replace view {{var('3rdeye_database')}}.{{var('ods_schema')}}.smart_truck_outbound_deleted_stops as 
select 
'stopId='||OUTBOUND_ST_CUSTOMER_STOP_PKEY
as content from {{ source('3rdeye_stg', 'outbound_st_customer_stop') }}
where IUD_ACTION = 'DELETE' and SITE_ID='{{jv_site_id}}' and LOB='{{jv_lob}}'

    {% endset %}

    {{ return(query) }}

{% endmacro %}