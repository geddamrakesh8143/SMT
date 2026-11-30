{{
    config(
        materialized='table',
        alias='resi_cntrct_mtnc_srvc_pre_update'        
    )
}}

select * from {{ source('resiaddress_stg', 'MAINTENANCE_SERVICE_VW') }}
