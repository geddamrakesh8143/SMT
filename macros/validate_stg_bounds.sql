{% macro validate_stg_bounds(lnd_table, stg_table) %}

    {% set query %}

        WITH config AS (
            SELECT ATTR_VALUE::INT AS threshold_count
            FROM {{ var('reference_db') }}.ods.st_config_attr
            WHERE CONFIG_ID_1 = 'e2e_audit_rules'
              AND ATTR_NAME = 'count'
        ),

        lnd_count AS (
            SELECT COUNT(*) AS lnd_record_count
            FROM {{ lnd_table }}
            WHERE audit_date = (
                SELECT MAX(audit_date)
                FROM {{ lnd_table }}
            )
        ),

        stg_count AS (
            SELECT COUNT(*) AS stg_record_count
            FROM {{ stg_table }}
        )

        SELECT
            l.lnd_record_count,
            s.stg_record_count,
            ABS(l.lnd_record_count - s.stg_record_count) AS count_difference,
            c.threshold_count,

            CASE
                WHEN (l.lnd_record_count - s.stg_record_count) > c.threshold_count
                    THEN 'FAIL'
                ELSE 'GOOD'
            END AS validation_status

        FROM lnd_count l
        CROSS JOIN stg_count s
        CROSS JOIN config c

    {% endset %}

    {% if execute %}

        {% set results = run_query(query).rows[0] %}

        {% set lnd_count = results['LND_RECORD_COUNT'] | int %}
        {% set stg_count = results['STG_RECORD_COUNT'] | int %}
        {% set count_difference = results['COUNT_DIFFERENCE'] | int %}
        {% set threshold_count = results['THRESHOLD_COUNT'] | int %}
        {% set validation_status = results['VALIDATION_STATUS'] %}

        {{ log(
            "LND Count: " ~ lnd_count ~
            " | STG Count: " ~ stg_count ~
            " | Difference: " ~ count_difference ~
            " | Allowed Threshold: " ~ threshold_count,
            info=True
        ) }}

        {% if validation_status == 'GOOD' %}

            {{ log(
                "Validation Passed. Count of records arrived is above the predefined threshold.",
                info=True
            ) }}

        {% else %}

            {{ exceptions.raise_compiler_error(
                "Validation Failed. LND Count: " ~ lnd_count ~
                ", STG Count: " ~ stg_count ~
                ", Difference: " ~ count_difference ~
                ", Threshold: " ~ threshold_count ~ ". Count of records arrived in the current run is lesser than the previous count"
            ) }}

        {% endif %}

    {% endif %}

{% endmacro %}