{% macro generate_s3_unload_smt36_views() %}
    {# Fetch distinct SITE_CD and CUS_ID combinations #}
    {% set query %}
    SELECT DISTINCT SITE_CD, CUS_ID
    FROM {{ this }}
    {% endset %}

    {# Run the query and check the result #}
    {% set query_result = run_query(query) %}

    {% if not query_result %}
        {% do log("Query execution failed or returned no results!", info=true) %}
        {{ return("No rows to process.") }}
    {% endif %}

    {# Convert query result to a dictionary #}
    {% set rows = query_result.rows %}

    {% if rows is none or rows | length == 0 %}
        {% do log("No data found in FCT_SMART_TRUCK_VW!", info=true) %}
        {{ return("No rows to process.") }}
    {% endif %}
    {% for row in rows %}
        {% set site_cd = row['SITE_CD'] %}
        {% set cus_id = row['CUS_ID'] %}

        {# Define the view name #}
        {% set view_name = var('EV_XFORM_DB') ~ '.' ~ var('EV_XFORM') ~ '.' ~ 'FCT_SMART_TRUCK_OUTBOUND_SITE_TO_EXPORT_VW_' ~ cus_id %}

        {# Create a model dynamically for each combination #}
        {% do log("Creating view for SITE_CD: " ~ site_cd ~ ", CUS_ID: " ~ cus_id, info=true) %}

        {%- set query -%}
        CREATE OR REPLACE VIEW {{ view_name }} AS
        SELECT 
            CASE WHEN LIBRARY_NM IS NULL THEN '""' ELSE '"' || LIBRARY_NM || '"' END AS LIBRARY_NM,
            CASE WHEN COMPNY IS NULL THEN '""' ELSE '"' || COMPNY || '"' END AS COMPNY,
            CUSTOMER_ AS CUSTOMER_,
            CUSTOMER_UNIQUE_NO AS CUSTOMER_UNIQUE_NO,
            CASE WHEN CUS_ID IS NULL THEN '""' ELSE '"' || CUS_ID || '"' END AS CUS_ID,
            CASE WHEN NAME IS NULL THEN '""' ELSE '"' || NAME || '"' END AS NAME,
            CASE WHEN HOUSE_ IS NULL THEN '""' ELSE '"' || TRIM(HOUSE_) || '"' END AS HOUSE_,
            CASE WHEN STREET IS NULL THEN '""' ELSE '"' || STREET || '"' END AS STREET,
            CASE WHEN ADDR_2 IS NULL THEN '""' ELSE '"' || ADDR_2 || '"' END AS ADDR_2,
            CASE WHEN CITY IS NULL THEN '""' ELSE '"' || CITY || '"' END AS CITY,
            CASE WHEN STATE IS NULL THEN '""' ELSE '"' || STATE || '"' END AS STATE,
            CASE WHEN ZIPCOD IS NULL THEN '""' ELSE '"' || ZIPCOD || '"' END AS ZIPCOD,
            ERL_LATD AS ERL_LATD,
            ERL_LGTD AS ERL_LGTD,
            SVC_LOC_LATD AS SVC_LOC_LATD,
            SVC_LOC_LGTD AS SVC_LOC_LGTD,
            MAS_EQLAT AS MAS_EQLAT,
            MAS_EQLONG AS MAS_EQLONG,
            CASE WHEN SERVICE_CODE IS NULL THEN '""' ELSE '"' || SERVICE_CODE || '"' END AS SERVICE_CODE,
            CASE WHEN SERVICE_DESC IS NULL THEN '""' ELSE '"' || SERVICE_DESC || '"' END AS SERVICE_DESC,
            SERVICE_UNIQUE_ID AS SERVICE_UNIQUE_ID,
            SERVICE_QUANTITY AS SERVICE_QUANTITY,
            CASE WHEN EQCODE IS NULL THEN '""' ELSE '"' || EQCODE || '"' END AS EQCODE,
            CASE WHEN EQDESC IS NULL THEN '""' ELSE '"' || EQDESC || '"' END AS EQDESC,
            CASE WHEN EQTYPE IS NULL THEN '""' ELSE '"' || EQTYPE || '"' END AS EQTYPE,
            CONTSERIAL AS CONTSERIAL,
            CASE WHEN DAY_OF_WEEK_NM IS NULL THEN '""' ELSE '"' || DAY_OF_WEEK_NM || '"' END AS DAY_OF_WEEK_NM,
            CASE WHEN RTE_NUM IS NULL THEN '""' ELSE '"' || RTE_NUM || '"' END AS RTE_NUM,
            CASE WHEN SITE_CD IS NULL THEN '""' ELSE '"' || SITE_CD || '"' END AS SITE_CD,
            MA_CD AS MARKET_AREA,
            CASE WHEN MATERIAL_CATEGORY IS NULL THEN '""' ELSE '"' || MATERIAL_CATEGORY || '"' END AS MATERIAL_CATEGORY,
            CASE WHEN MUNICP IS NULL THEN '""' ELSE '"' || MUNICP || '"' END AS MUNICP,
            CASE WHEN MUNCIPDESC IS NULL THEN '""' ELSE '"' || MUNCIPDESC || '"' END AS MUNCIPDESC,
            CONTRM AS CONTRM,
            CASE WHEN CONTRACT_TYPE IS NULL THEN '""' ELSE '"' || CONTRACT_TYPE || '"' END AS CONTRACT_TYPE
        FROM {{ source('3rdeye_stg', 'fct_smart_truck_outbound_slvt_cust_container_vw') }}
        WHERE SITE_CD = '{{ site_cd }}' AND CUS_ID = '{{ cus_id }}'
        {%- endset -%}

        {# Execute the dynamic SQL to create the view #}
        {% do run_query(query) %}
        {# Determine PATH and NAME dynamically #}
        {% set JV_PATH = 's3://' ~ var('ev_datalake_eadm_bucket') ~ '/ccdb/residential/container/' if cus_id == 'R' else 's3://' ~ var('ev_datalake_eadm_bucket') ~ '/ccdb/commercial/container/'
        %}
        {% set current_timestamp_query %}
        SELECT TO_CHAR(CURRENT_DATE, 'YYYY-MM-DD') AS formatted_date
        {% endset %}

        {% set result = run_query(current_timestamp_query) %}
        {% set formatted_date = result.columns[0][0] %}
        {% set JV_FILE_NAME = site_cd ~ '_' ~ cus_id ~ '_' ~ formatted_date ~ '_customer_container.csv' %}

        {# Log the determined PATH and NAME for transparency #}
        {% do log("PATH: " ~ JV_PATH, info=true) %}
        {% do log("NAME: " ~ JV_FILE_NAME, info=true) %}

        {# Export to S3 Location using macro#}

        {%- set file_format = {'field_delimiter': '|'} -%}
        {%- set config_options = {'header': 'TRUE', 'overwrite': 'TRUE', 'max_file_size': '1600000000', 'single_file' : 'TRUE'} -%}
        
        {% set query = export_table_to_s3_as_csv_new(JV_PATH ~ JV_FILE_NAME, view_name,file_format,config_options ) %}

        {% do run_query(query) %}
    {% endfor %}
{% endmacro %}