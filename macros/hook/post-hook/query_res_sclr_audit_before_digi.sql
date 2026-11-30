{% macro query_res_sclr_audit_before_digi() %}
    {% set query %}
        SELECT COUNT(*) as COUNT from (
        SELECT S.SITE_CD,S.LOB_CD, P.SMART_TRUCK_FLAG from {{source('3rdeye_stg','smarttruck_config_audit_live')}} S 
        LEFT OUTER JOIN {{ref('ods_st_site_config')}} P ON S.SITE_CD=P.SITE_CD and S.LOB_CD=P.LOB_CD
        ) where  nvl(SMART_TRUCK_FLAG, 'N') = 'N'
    {% endset %}
    {% if execute %}
        {% set jv_error_records = run_query(query).rows[0].values()[0] %}
        {% if jv_error_records != 0 %}
         {{ exceptions.raise_compiler_error("Audit Before dgi") }}  
        {% endif %}
    {% endif %}
{% endmacro %}