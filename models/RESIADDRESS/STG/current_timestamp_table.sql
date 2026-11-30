{{
    config(
        materialized='table'  
    )
}}
select to_timestamp(current_timestamp()) as CURR_TIME