{% macro smarttruck_config_live_pre_hook() %}

    {% set location = 's3://'~var('ev_3rdeye_s3')~'/Smarttruck_Site_Config/active/' %}
    {% set smarttruck_config_slvt_live_columns = '"SITE_CD", "LOB_CD"' %}
    {% set smarttruck_config_digital_live_columns = '"SITE_CD", "LOB_CD", "REAR_LOAD_CONFIG"' %}
    {% set smarttruck_config_audit_live_columns = '"SITE_CD", "LOB_CD"' %}

    {% set file_format = {'skip_header': '1',
                            'skip_blank_lines': 'FALSE', 'trim_space': 'FALSE',
                            'error_on_column_count_mismatch': 'FALSE','replace_invalid_characters': 'FALSE',
                        'empty_field_as_null': 'TRUE'  } %}

    {% set query %}

    {% set _ = file_format.update({'pattern': '.*SLVT_LIVE.*' } )  %}

    {{ingest_s3_to_table(location,source('3rdeye_stg','smarttruck_config_slvt_live'),smarttruck_config_slvt_live_columns,true, file_format)}};
    {% set _ = file_format.update({'pattern': '.*DIGITAL_LIVE.*' } )  %}
    {{ingest_s3_to_table(location,source('3rdeye_stg','smarttruck_config_digital_live'),smarttruck_config_digital_live_columns,true, file_format)}};
    {% set _ = file_format.update({'pattern': '.*AUDIT_LIVE.*' } )  %}
    {{ingest_s3_to_table(location,source('3rdeye_stg','smarttruck_config_audit_live'),smarttruck_config_audit_live_columns,true, file_format)}};

    {% endset %}

    {{query}}
{% endmacro %}
