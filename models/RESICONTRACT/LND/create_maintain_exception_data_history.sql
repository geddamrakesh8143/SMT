{{ config(materialized="incremental", alias="CREATE_MAINTAIN_EXCEPTION_DATA_HISTORY") }}


WITH new_data AS (
    select
    WML_ID,
    ZONE_ID,
    ADDRESS_1,
    ADDRESS_2,
    CITY,
    STATE,
    ZIP,
    CUSTOMER_UNIQUE_NO,
    EXCLUDE_FLG,
    PROGRAMATICALLY_IDENTIFIED_FLG,
    EXISTING_CUSTOMER_NO,
    current_date CREATE_DTM 
from {{ source('resicontract_stg', 'create_maintain_exception_data_latest') }} -- Your source table from which data is pulled
)

SELECT * FROM new_data

{% if is_incremental() %}
    -- In the case of incremental runs, no filtering is applied.
    -- All rows are appended
{% endif %}