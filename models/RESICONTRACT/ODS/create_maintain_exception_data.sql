{{ config(materialized="incremental", unique_key=["WML_ID", "address_1", "address_2", "city", "state", "zip"]) }}

with
    source_data as (
        select
            case when tgt.wml_id is null then src.wml_id else tgt.wml_id end as wml_id,
            src.zone_id,
            upper(src.address_1) as address_1,
            upper(src.address_2) as address_2,
            upper(src.city) as city,
            upper(src.state) as state,
            src.zip,
            src.customer_unique_no,
            upper(src.exclude_flg) as exclude_flg,
            upper(src.programatically_identified_flg) as programatically_identified_flg,
            src.existing_customer_no,
            case
                when tgt.wml_id is null then current_date else tgt.create_dtm
            end as create_dtm,
            current_date as update_dtm,
            nvl(tgt.update_dtm, current_date) as tgt_update_dtm
        from
            {{ source("resicontract_stg", "create_maintain_exception_data_latest") }} src
        left join {{ this }} tgt on src.wml_id = tgt.wml_id
        and equal_null(ltrim(rtrim(upper(src.address_1))), ltrim(rtrim(tgt.address_1)))
        and equal_null(ltrim(rtrim(upper(src.address_2))), ltrim(rtrim(tgt.address_2)))
        and equal_null(ltrim(rtrim(upper(src.city))), ltrim(rtrim(tgt.city)))
        and equal_null(ltrim(rtrim(upper(src.state))), ltrim(rtrim(tgt.state)))
        and equal_null(ltrim(rtrim(src.zip)), ltrim(rtrim(tgt.zip)))
    )

select
    wml_id,
    zone_id,
    address_1,
    address_2,
    city,
    state,
    zip,
    customer_unique_no,
    exclude_flg,
    programatically_identified_flg,
    existing_customer_no,
    create_dtm,
    update_dtm
from source_data

{% if is_incremental() %}
    -- Only process new or changed records 
    where update_dtm >= tgt_update_dtm
{% endif %}
