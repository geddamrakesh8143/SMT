{{
    config(
        materialized='table',
        alias='resi_cntrct_mtnc_batch_id'   
    )
}}

select to_varchar(current_timestamp(),'yyyyMMddHH24mmss') batch_id