{{
    config(
        materialized="table",
        post_hook=[
            "TRUNCATE TABLE {{ source('resicontract_ods', 'maintain_customer_exception_data') }}",
            "INSERT INTO {{ source('resicontract_ods', 'maintain_customer_exception_data') }} (customer_unique_no, zone_id, address_1, address_2, city, state, zip, wml_id, screen1_flag, screen2_flag, screen5_flag, screen18_flag, screen31_flag, create_dtm) SELECT customer_unique_no, zone_id, address_1, address_2, city, state, zip, wml_id, screen1_flag, screen2_flag, screen5_flag, screen18_flag, screen31_flag, current_date FROM {{ source('resicontract_stg', 'maintain_customer_exception_data_latest') }}",
        ],
    )
}}

select 1 as dummy_col
