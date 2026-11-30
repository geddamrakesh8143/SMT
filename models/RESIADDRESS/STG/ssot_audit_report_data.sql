--AND IFNULL(TRY_TO_TIMESTAMP(TIME_STAMP),'1900-01-01 00:00:00.000') <= ltrim(rtrim(REPLACE(REPLACE(CURRENT_TIMESTAMP(),'-0700',''),CURRENT_DATE(),CURRENT_DATE-30)))
{{
    config(
        materialized='table',
        pre_hook= "
                    DELETE FROM {{ source('resiaddress_stg', 'audit_report_data') }}
                    WHERE  IFNULL(TRY_TO_DATE(SUBSTRING(PARTITION_KEY,1,10)),'1900-01-01') <=  CURRENT_DATE()-30   
                  "
        
    )
}}

select count(*) to_be_deleted from {{ source('resiaddress_stg', 'audit_report_data') }}
WHERE  IFNULL(TRY_TO_DATE(SUBSTRING(PARTITION_KEY,1,10)),'1900-01-01') <=  CURRENT_DATE()-30