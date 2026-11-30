{% macro load_data_to_table_from_s3(table, columns) %}
    {% set query %}
    -- Log the table name and column names for debugging
    {% do log("Truncating table: " ~ table, info=True) %}
    {% do log("Columns: " ~ columns | join(", "), info=True) %}

    -- Step 1: Split the table name into schema and table name
    {% set db_name = (env_var("DBT_DOMAIN") | lower) ~ "_resicontract" %}
    {% set table_parts = table.split(".") %}
    {% set schema_name = table_parts[0] %}
    {% set table_name = table_parts[1] %}

    -- Combine schema and table name into fully qualified table name
    {% set full_table_name = db_name ~ "." ~ schema_name ~ "." ~ table_name %}

    -- Log the full table name
    {% do log("Full table name: " ~ full_table_name, info=True) %}

    -- Step 2: Truncate the table before loading new data
    {% do log("Truncating table: " ~ full_table_name, info=True) %}

    TRUNCATE TABLE {{ full_table_name }};

    -- Step 3: Copy data from S3 into the table
    {% do log("Running COPY INTO statement for table: " ~ full_table_name, info=True) %}
    COPY INTO {{ full_table_name }} (
        {%- for column in columns -%}
            "{{ column }}"{{ ',' if not loop.last }}
        {%- endfor -%}
    )
    FROM 
    's3://eadm-aws-3e-event-{{ env_var("DBT_AWS_DOMAIN") | lower }}/cancel_accounts/'
    STORAGE_INTEGRATION = {{ env_var('DBT_STORAGE_INTEGRATION') }}
    PATTERN = ''
    FILE_FORMAT = (
        TYPE = CSV,
        COMPRESSION = AUTO,
        SKIP_HEADER = 1,
        SKIP_BLANK_LINES = FALSE,
        TRIM_SPACE = FALSE,
        ERROR_ON_COLUMN_COUNT_MISMATCH = FALSE,
        REPLACE_INVALID_CHARACTERS = FALSE,
        EMPTY_FIELD_AS_NULL = TRUE
    )
    ON_ERROR = 'ABORT_STATEMENT'
    PURGE = FALSE
    TRUNCATECOLUMNS = FALSE
    FORCE = TRUE;

    -- Check if data was copied and log the status
    {% do log("COPY INTO finished successfully.", info=True) %}

        -- Step 4: Insert default values into the newly copied data
    {% do log(
        "Inserting default values into the table: " ~ full_table_name,
        info=True,
    ) %}
    UPDATE {{ full_table_name }}
    SET 
        VCR_CODE = 'MSC',
        VCR_DESCRIPTION = 'MISCELLANEOUS',
        CANCEL_DATE = CURRENT_DATE()
    WHERE 
        VCR_CODE IS NULL
        OR VCR_DESCRIPTION IS NULL
        OR CANCEL_DATE IS NULL;

    {% do log("Update statement completed successfully.", info=True) %}

    {% endset %}

    -- Execute the query
    {{ run_query(query) }}

    {% do log("Update statement completed successfully.", info=True) %}

{% endmacro %}
