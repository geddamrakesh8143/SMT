{%macro set_audit_info() %}

{% set query %}
        SET (JV_AUDIT_ID,JV_AUDIT_LOAD_DTM,JV_FOLDER_TO_SUB) =
            (select  
            {{source('meta_public','seq_mat_load_log')}} id
            , TO_TIMESTAMP_NTZ(current_timestamp) ts
            , TO_VARCHAR(current_timestamp, 'yyyymmdd' ) sf
            from dual);
        select $JV_AUDIT_ID, $JV_AUDIT_LOAD_DTM, $JV_FOLDER_TO_SUB;
{% endset %}
{{query}}

{%endmacro %}