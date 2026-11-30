{% macro stage_to_land_insert(database,schema,table,timestamp_column) %}

    {% set landing_tbl_nm = database ~ '.ODS.' ~ table %}
    {% set tbl_rel = adapter.Relation.create(database=database, schema=schema, identifier=table) %}
    {%- set columns = adapter.get_columns_in_relation(tbl_rel) -%}

    {% set query %}
        INSERT INTO {{landing_tbl_nm}} ({% for column in columns %} "{{column.name}}" {{- ',' if not loop.last -}} {%- endfor -%}, {{ timestamp_column }} ) 
        SELECT {% for column in columns %} "{{column.name}}" {{- ',' if not loop.last -}} {%- endfor -%}, CURRENT_TIMESTAMP::TIMESTAMP_LTZ AS {{ timestamp_column }}
        FROM {{database}}.{{schema}}.{{table}}

    {% endset %}

{{ query }}

{% endmacro %}