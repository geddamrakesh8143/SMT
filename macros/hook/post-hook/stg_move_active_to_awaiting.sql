{% macro stg_move_active_to_awaiting() %}
{% set date_folder_query %}
    SELECT TO_CHAR(CONVERT_TIMEZONE('America/Chicago', CURRENT_TIMESTAMP), 'Smarttruck_Site_Config/archive/YYYYMMDD_HH24_MI/') AS current_central_time;
{% endset %}
{% set results = run_query(date_folder_query) %}
{% if execute %}
{% set date_folder = results.columns[0].values()[0] %}
{% else %}
{% set date_folder = '' %}
{% endif %}

{% set from_bucket_name = var('ev_3rdeye_s3')~'/'~var('jv_bucket_from_active') %}
{% set to_bucket_name = var('ev_3rdeye_s3')~'/'~date_folder %}
{% set from_stage = 'from_stage' %}
{% set to_stage = 'to_stage' %}
{% set query %}
    {{create_temp_external_stage(from_bucket_name,from_stage)}}
    {{create_temp_external_stage(to_bucket_name,to_stage)}}

    copy files into @{{get_stage_name(to_stage)}}
    from @{{get_stage_name(from_stage)}}
    files = ('SLVT_LIVE.csv','AUDIT_LIVE.csv','DIGITAL_LIVE.csv');

    rm @{{get_stage_name(from_stage)}} pattern = '^{{var('jv_bucket_from_active')}}(SLVT_LIVE\.csv|AUDIT_LIVE.csv|DIGITAL_LIVE.csv)$';
{% endset %}
{{log(query)}}
{{query}}

{% endmacro %}