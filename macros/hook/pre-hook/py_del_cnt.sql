{% macro py_del_cnt() %}
{% set query %}
with jv_del_thrshld_cnt as  (
Select ATTR_VALUE from {{source('reference_ods', 'st_config_attr')}} where 
CONFIG_ID_1 = 'ST_SMT36_CUST_STOP_DEL_THRSHLD_CNT' AND ATTR_NAME = 'DEL_THRSHLD_CNT'
)
, jv_del_stp_cnt as (
    Select count(1) del_stp_cnt from {{source('3rdeye_stg', 'outbound_st_customer_stop')}} where IUD_ACTION = 'DELETE'
)

select IFF(JV_DEL_THRSHLD_CNT.ATTR_VALUE >= JV_DEL_STP_CNT.del_stp_cnt,1,0) AS JV_DELETE_CHK, ATTR_VALUE,del_stp_cnt from  jv_del_thrshld_cnt,jv_del_stp_cnt ;
{% endset %}

{% if execute %}
    {% set results =  run_query(query).rows[0].values() %}
    {% set jv_delete_chk = results[0] %}
    {% set attr_value = results[1] %}
    {% set del_stp_cnt = results[2] %}
    {{ log('Business Defined Threshold value is: '~attr_value, info=true)}}
    {{log('Delete which we are going to send to 3rdEYE: '~del_stp_cnt, info=true)}}
    {{ log('jv_delete_chk: '~jv_delete_chk )}}
    
    {% if jv_delete_chk == 1 %}
        {{log('Delete count is lower than threshold, good to go', info=true)}}

        
        {{ log('Executing INSERT/MODIFY/DELETE operations...', info=true) }}
        {% set insert_modify_result = orch_smt36_000_stops_outbound() %}
        {{ log('Both INSERT/MODIFY and DELETE operations completed successfully', info=true) }}
         
        {{ log('Executing Archive operations...', info=true) }}
        {% set archive = move_smarttruck_stops_to_archive() %}
        
        {{ log('Archive operations completed successfully', info=true) }}

    {% else %}
        {{log('Delete count is greater than threshold, executing only INSERT/MODIFY operations', info=true)}}
        
        {{ log('Executing INSERT/MODIFY operations...', info=true) }}
        {% set insert_modify_result = orch_smt36_000_stops_outbound_insert_modify() %}
        
        {{ log('Executing additional UPDATE operations...', info=true) }}
        {% set update_stmt %}
        UPDATE {{source('3rdeye_ods', 'outbound_st_customer_stop')}} a
        SET a.site_id = b.site_id,
            a.customer_unique_no = b.customer_unique_no,
            a.library_nm= b.library_nm,
            a.compny = b.compny,
            a.customer = b.customer,
            a.contserial = b.contserial,
            a.latitude = b.latitude,
            a.longitude = b.longitude,
            a.customer_name = b.customer_name,
            a.address_line_1 = b.address_line_1,
            a.address_line_2 = b.address_line_2,
            a.house_number = b.house_number,
            a.city = b.city,
            a.state = b.state,
            a.zipcode = b.zipcode,
            a.service_code = b.service_code,
            a.service_unique_id = b.service_unique_id,
            a.eqdesc = b.eqdesc,
            a.material_category = b.material_category,
            a.service_quantity = b.service_quantity,
            a.service_desc = b.service_desc,
            a.lob = b.lob,
            a.create_dtm = b.create_dtm,
            a.modify_dtm = b.modify_dtm,
            a.delete_dtm = b.delete_dtm,
            a.iud_action = b.iud_action,
            a.load_view_type = b.load_view_type,
            a.audit_id = to_number(to_char(current_timestamp(), 'YYYYMMDDHH24')) 
        FROM {{source('3rdeye_stg', 'outbound_st_customer_stop')}} b
        WHERE a.outbound_st_customer_stop_pkey = b.outbound_st_customer_stop_pkey
        AND b.IUD_ACTION <> 'DELETE'
        {% endset %}
        {% set update_result = run_query(update_stmt) %}
        
        
        {% if modules.time %}
            {% set _ = modules.time.sleep(2) %}
        {% endif %}
        
        
        {{ log('Executing additional INSERT operations...', info=true) }}
        {% set insert_stmt %}
        INSERT INTO {{source('3rdeye_ods', 'outbound_st_customer_stop')}}
        (
            outbound_st_customer_stop_pkey,
            site_id,
            customer_unique_no,
            library_nm,
            compny,
            customer,
            contserial,
            latitude,
            longitude,
            customer_name,
            address_line_1,
            address_line_2,
            house_number,
            city,
            state,
            zipcode,
            service_code,
            service_unique_id,
            eqdesc,
            material_category,
            service_quantity,
            service_desc,
            lob,
            create_dtm,
            modify_dtm,
            delete_dtm,
            iud_action,
            load_view_type,
            audit_id
        )
        SELECT a.outbound_st_customer_stop_pkey,
            a.site_id,
            a.customer_unique_no,
            a.library_nm,
            a.compny,
            a.customer,
            a.contserial,
            a.latitude,
            a.longitude,
            a.customer_name,
            a.address_line_1,
            a.address_line_2,
            a.house_number,
            a.city,
            a.state,
            a.zipcode,
            a.service_code,
            a.service_unique_id,
            a.eqdesc,
            a.material_category,
            a.service_quantity,
            a.service_desc,
            a.lob,
            a.create_dtm,
            a.modify_dtm,
            a.delete_dtm,
            a.iud_action,
            a.load_view_type,
            to_number(to_char(current_timestamp(), 'YYYYMMDDHH24')) as audit_id
        FROM {{source('3rdeye_stg', 'outbound_st_customer_stop')}} a 
        LEFT JOIN {{source('3rdeye_ods', 'outbound_st_customer_stop')}} b 
        ON a.outbound_st_customer_stop_pkey = b.outbound_st_customer_stop_pkey 
        WHERE a.IUD_ACTION <> 'DELETE' AND b.outbound_st_customer_stop_pkey is null
        {% endset %}
        {% set insert_result = run_query(insert_stmt) %}

        
        {% if modules.time %}
            {% set _ = modules.time.sleep(1) %}
        {% endif %}

        
        {{ log('Executing Archive operations...', info=true) }}
        {% set archive = move_smarttruck_stops_to_archive() %}
        
        {{ log('Archive operations completed successfully', info=true) }}
        
        {{ log('INSERT/MODIFY operations completed. Additional INSERT/UPDATE statements executed.', info=true) }}
        {{ log('Now stopping the job due to delete threshold breach.', info=true) }}
        {{log('Delete count is greater than threshold, stopping the job', info=true)}}
        {{ exceptions.raise_compiler_error("Bulk Delete Alert") }}
    {% endif %}
{% endif %}

{% endmacro %}