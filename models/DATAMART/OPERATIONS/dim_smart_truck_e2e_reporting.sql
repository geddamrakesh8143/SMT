{{
    config(
        materialized='table'
    )
}}


select * from {{ source('resiaddress_ods', 'E2E_REPORTING_SNAPSHOT_ELIGIBLE_VW') }}