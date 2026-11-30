{{ config(materialized="incremental", alias="MAINTAIN_CUSTOMER_EXCEPTION_DATA_HISTORY") }}


WITH new_data AS (
    select
    CUSTOMER_UNIQUE_NO,
    ZONE_ID,
    WML_ID,
    SCREEN1_FLAG,
    SCREEN2_FLAG,
    SCREEN5_FLAG,
    SCREEN18_FLAG,
    SCREEN31_FLAG,
    EXCEPTION_REASON,
    current_timestamp() CREATE_DTM 
from {{ source('resicontract_stg', 'maintain_customer_exception_data_latest') }} -- Your source table from which data is pulled
)

SELECT * FROM new_data

{% if is_incremental() %}
    -- In the case of incremental runs, no filtering is applied.
    -- All rows are appended
{% endif %}