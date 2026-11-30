{% macro get_anonymus_js_stored_procedure_sql_stops_outbound(
    query_res_sclr_query,
    prepare_added_stops,
    prepare_modified_stops,
    prepare_deleted_stops
) %}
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
            `{{create_temp_external_stage(var('ev_smt_s3_bucket'), 'copy_files_ev_smt_s3_bucket_stg','DBT_STORAGE_INTEGRATION_OPS')}}`
            } );
        var result1 = statement1.execute();

        var statement1 = snowflake.createStatement( { sqlText:
            `{{query_res_sclr_query}}`
            } );
        var result1 = statement1.execute();
        result1.next();
        var add_folder  = result1.getColumnValue(1);
        var modify_folder = result1.getColumnValue(2);
        var del_folder  = result1.getColumnValue(3);

        var add_fileName  = result1.getColumnValue(4);
        var modify_fileName  = result1.getColumnValue(5);
        var del_fileName  = result1.getColumnValue(6);

        var add_file_prefix = add_folder+add_fileName+'.json'
        var modify_file_prefix = modify_folder+modify_fileName+'.json'
        var del_file_prefix = del_folder+del_fileName+'.json'

        var statement1 = snowflake.createStatement( { sqlText:
            `{{prepare_added_stops}}`
            } );
        statement1.execute();
        var statement1 = snowflake.createStatement({
                sqlText: `{{get_copy_into_query('add_file_prefix','smart_truck_outbound_added_stops',true)}}`
                }
                );
        statement1.execute();
        var statement1 = snowflake.createStatement( { sqlText:
            `{{prepare_modified_stops}}`
            } );
        statement1.execute();
        var statement1 = snowflake.createStatement({
                sqlText: `{{get_copy_into_query('modify_file_prefix','smart_truck_outbound_modified_stops')}}`
                }
                );
        statement1.execute();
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
                sqlText: `COPY FILES INTO @{{ get_stage_name('copy_files_ev_smt_s3_bucket_stg')}}/outbound/${add_folder} FROM @{{ get_stage_name('copy_files_smart_3rdeye_bkt_stg')}}/${add_folder}`
                }
                );
        statement1.execute();

        var statement1 = snowflake.createStatement({
                sqlText: `COPY FILES INTO @{{ get_stage_name('copy_files_ev_smt_s3_bucket_stg')}}/outbound/${modify_folder} FROM @{{ get_stage_name('copy_files_smart_3rdeye_bkt_stg')}}/${modify_folder}`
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

{% macro orch_smt36_000_stops_outbound() %}

    {% set sql_statement %}
    select DISTINCT SITE_ID as JV_SITE_ID, LOB as JV_LOB from {{ source('3rdeye_stg', 'outbound_st_customer_stop') }}
    {% endset %}

    {%- set results = run_query(sql_statement) -%}
    {%- if execute -%} {% set results_list = results.rows.values() %}
    {%- else -%} {% set results_list = [] %}
    {%- endif -%}
    {% set has_error = namespace(error=false) %}
    {{ log("--------------------") }}
    {{ log("No.Of Iterations Generated : " ~ results_list | length) }}
    {{ log("--------------------") }}
    {% for record in results_list %}
        {% set jv_site_id = record[0] %}
        {% set jv_lob = record[1] %}
        {{log('jv_site_id: '~jv_site_id)}}
        {{log('jv_lob: '~jv_lob)}}
        {{ log("--------------------") }}
        {% set query_res_sclr = query_res_sclr_form_namings_stops_outbound(
            jv_site_id, jv_lob
        ) %}
        {% set prepare_added_stops = trans_smt36_040_prepare_added_stops(
            jv_site_id, jv_lob
        ) %}
        {% set prepare_modified_stops = trans_smt36_050_prepare_modifed_stops(
            jv_site_id, jv_lob
        ) %}
        {% set prepare_deleted_stops = trans_smt36_060_prepare_deleted_stops(
            jv_site_id, jv_lob
        ) %}

        {% set sp_sql = get_anonymus_js_stored_procedure_sql_stops_outbound(
            query_res_sclr,
            prepare_added_stops,
            prepare_modified_stops,
            prepare_deleted_stops,
        ) %}
        {{ log("Executing The query: " ~ sp_sql) }}
        {% set result = run_query(sp_sql) %}
        {% if execute %}
            {% set status = result[0].values()[0] %}
            {% if status != "Succeeded" %}
                {{
                    log(
                        "Failed to Execute the Query with error: {}".format(status),
                        info=true,
                    )
                }}
                {% set has_error.error = true %}
            {% endif %}
        {% endif %}
    {% endfor %}

    {% if has_error.error %}
        {{ exceptions.raise_compiler_error("Job Failed") }}
    {% endif %}


{% endmacro %}

{% macro query_res_sclr_form_namings_stops_outbound(jv_site_id, jv_lob) %}

    {% set query %}
select 
'stops/'||'{{jv_site_id}}'||'/add/'    as add_folder, 
'stops/'||'{{jv_site_id}}'||'/modify/' as modify_folder, 
'stops/'||'{{jv_site_id}}'||'/delete/' as del_folder, 
iff('{{jv_lob}}'='R', 'stops_add_'||'{{jv_site_id}}'||'_resi_'||TO_VARCHAR(CURRENT_TIMESTAMP, 'YYYY_MM_DD_HH12_mi_PM'),'stops_add_'||'{{jv_site_id}}'||'_'||TO_VARCHAR(CURRENT_TIMESTAMP, 'YYYY_MM_DD_HH12_mi_PM')) as add_fileName,
iff('{{jv_lob}}'='R', 'stops_mod_'||'{{jv_site_id}}'||'_resi_'||TO_VARCHAR(CURRENT_TIMESTAMP, 'YYYY_MM_DD_HH12_mi_PM'),'stops_mod_'||'{{jv_site_id}}'||'_'||TO_VARCHAR(CURRENT_TIMESTAMP, 'YYYY_MM_DD_HH12_mi_PM')) as modify_fileName,
iff('{{jv_lob}}'='R', 'stops_del_'||'{{jv_site_id}}'||'_resi_'||TO_VARCHAR(CURRENT_TIMESTAMP, 'YYYY_MM_DD_HH12_mi_PM'),'stops_del_'||'{{jv_site_id}}'||'_'||TO_VARCHAR(CURRENT_TIMESTAMP, 'YYYY_MM_DD_HH12_mi_PM')) as del_fileName
    {% endset %}

    {{ return(query) }}

{% endmacro %}

{% macro trans_smt36_040_prepare_added_stops(jv_site_id, jv_lob) %}

    {% set query %}

create or replace view {{var('3rdeye_database')}}.{{var('ods_schema')}}.smart_truck_outbound_added_stops as 
select 
'{' ||
'"tenantName":"Waste Management",' ||
'"division":"' || nvl(SITE_ID,'') || '",' ||
'"type":"FeatureCollection",'||
'"features":[ {'||
'"type":"Feature",'||
'"id":"'|| OUTBOUND_ST_CUSTOMER_STOP_PKEY || '",' ||
'"geometry":{  '||
'"type":"Point",'||
'"coordinates":[  '|| to_char(LONGITUDE) || ' , ' || to_char(LATITUDE) ||']},'||
'"properties":{'||
'"name":"'|| nvl(CUSTOMER_NAME,'') ||'",'||
'"address":{"street":"'||  ltrim(rtrim(to_char(nvl(HOUSE_NUMBER,'')))) ||' '|| nvl(ADDRESS_LINE_1,'') ||' '|| nvl(ADDRESS_LINE_2,'') ||'",'||
'"city":"'|| nvl(CITY,'') ||'",'||
'"state":"'|| nvl(STATE,'') ||'",'||
'"zip":"'|| nvl(ZIPCODE,'')||'"'||
'},'||
'"accountNumber":"'|| nvl(COMPNY,'') ||'-'|| to_char(CUSTOMER) ||'",'||

case when LOB='C' THEN '"commercial":{' WHEN LOB='R' THEN '"residential":{'  when LOB='0' THEN '"rolloff":{'  END ||
--'"commercial":{'||
--iif(CUST_DIM_COLLECT_LOB_KEY='C', '"commercial":{',   iif(CUST_DIM_COLLECT_LOB_KEY='R', '"residential":{' ,   iif(CUST_DIM_COLLECT_LOB_KEY='O', '"rolloff":{'  ))  )||
'"serviceCode":"'|| nvl(SERVICE_CODE,'') ||'-'||SERVICE_UNIQUE_ID||'",'||
case WHEN '{{jv_lob}}'='C' THEN '"quantity":0,' 
     WHEN '{{jv_lob}}'='R' THEN '"quantity":' || SERVICE_QUANTITY|| ',' END ||
'"equipmentType":"'  || nvl(EQDESC,'') ||'"'||
'},'||
'"materialCategory":"'||  nvl(MATERIAL_CATEGORY,'')  ||'",'||
--'"description":"'||SERVICE_DESCRIPTION||'"'||
'"description":"'|| nvl(SERVICE_DESC,'')  || '"'||
'}}]'||
'}'
as content from {{ source('3rdeye_stg', 'outbound_st_customer_stop') }}
where IUD_ACTION = 'INSERT' and SITE_ID='{{jv_site_id}}' and LOB='{{jv_lob}}'

    {% endset %}

    {{ return(query) }}

{% endmacro %}

{% macro trans_smt36_050_prepare_modifed_stops(jv_site_id, jv_lob) %}

create or replace view {{var('3rdeye_database')}}.{{var('ods_schema')}}.smart_truck_outbound_modified_stops as 
select 
'{' ||
'"tenantName":"Waste Management",' ||
'"division":"' || nvl(SITE_ID,'') || '",' ||
'"type":"FeatureCollection",'||
'"features":[ {'||
'"type":"Feature",'||
'"id":"'|| OUTBOUND_ST_CUSTOMER_STOP_PKEY || '",' ||
'"geometry":{  '||
'"type":"Point",'||
'"coordinates":[  '|| to_char(LONGITUDE) || ' , ' || to_char(LATITUDE) ||']},'||
'"properties":{'||
'"name":"'|| nvl(CUSTOMER_NAME,'') ||'",'||
'"address":{"street":"'||  ltrim(rtrim(to_char(nvl(HOUSE_NUMBER,'')))) ||' '|| nvl(ADDRESS_LINE_1,'') ||' '|| nvl(ADDRESS_LINE_2,'') ||'",'||
'"city":"'|| nvl(CITY,'') ||'",'||
'"state":"'|| nvl(STATE,'') ||'",'||
'"zip":"'|| nvl(ZIPCODE,'')||'"'||
'},'||
'"accountNumber":"'|| nvl(COMPNY,'') ||'-'|| to_char(CUSTOMER) ||'",'||

case when LOB='C' THEN '"commercial":{' WHEN LOB='R' THEN '"residential":{'  when LOB='0' THEN '"rolloff":{'  END ||
--'"commercial":{'||
--iif(CUST_DIM_COLLECT_LOB_KEY='C', '"commercial":{',   iif(CUST_DIM_COLLECT_LOB_KEY='R', '"residential":{' ,   iif(CUST_DIM_COLLECT_LOB_KEY='O', '"rolloff":{'  ))  )||
'"serviceCode":"'|| nvl(SERVICE_CODE,'') ||'-'||SERVICE_UNIQUE_ID||'",'||
case WHEN '{{jv_lob}}'='C' THEN '"quantity":0,' 
     WHEN '{{jv_lob}}'='R' THEN '"quantity":' || SERVICE_QUANTITY|| ',' END ||
'"equipmentType":"'  || nvl(EQDESC,'') ||'"'||
'},'||
'"materialCategory":"'||  nvl(MATERIAL_CATEGORY,'')  ||'",'||
--'"description":"'||SERVICE_DESCRIPTION||'"'||
'"description":"'|| nvl(SERVICE_DESC,'')  || '"'||
'}}]'||
'}'
as content from {{ref('outbound_st_customer_stop')}}  
where IUD_ACTION='UPDATE' and LOB='{{jv_lob}}' and SITE_ID='{{jv_site_id}}' 

{% endmacro %}

{% macro trans_smt36_060_prepare_deleted_stops(jv_site_id, jv_lob) %}

{% set query %}

create or replace view {{var('3rdeye_database')}}.{{var('ods_schema')}}.smart_truck_outbound_deleted_stops as 
select 
'stopId='||OUTBOUND_ST_CUSTOMER_STOP_PKEY
as content from {{ref('outbound_st_customer_stop')}} 
where IUD_ACTION = 'DELETE' and SITE_ID='{{jv_site_id}}' and LOB='{{jv_lob}}'

{% endset %}

{{return(query)}}

{% endmacro %}


{% macro get_copy_into_query(file_prefix,view_name,escape=false) %}

    {% set location = 's3://'~var('smart_3rdeye_bkt')~'/${'~file_prefix~'}' %}
    {% set table = var('3rdeye_database')~'.'~var('ods_schema')~'.'~view_name %}
    {% if escape %}
        {% set file_format = {'field_delimiter': '~~', 'escape': 'None'} %}
    {%else %}
        {% set file_format = {'field_delimiter': '~~'} %}
    {% endif%}
    {% set copy_options = {'overwrite': 'TRUE', 'single_file': 'TRUE', 'max_file_size': 2600000000} %}
    {% set query = export_table_to_s3_as_csv_new(location,table,file_format,copy_options) %}
    {{return(query)}}

{% endmacro %}
