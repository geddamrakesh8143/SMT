{{
    config(
        materialized='incremental',
		unique_key=['SITEIDCOMPANYCODEEVENTTYPELOB'],
		incremental_strategy='append',
        pre_hook=[
            "TRUNCATE TABLE {{ var('resiaddress_db') }}.STG.E2E_AUDIT_RULES;",
            "{{s3_to_snowflake(
                                                  var('ssot_bucket')
                                                , var('e2e_rules_folder')
                                                , '.*'
                                                , this
                                                , 'STG.E2E_AUDIT_RULES'
                                                , none
                                                , file_format={'null_if':['(None identified)','','(None Identified)']}
                                                , copy_options={'on_error':'ABORT_STATEMENT'}
                                                ) 
            }}",
            "{{validate_stg_bounds(lnd_table=this, stg_table=var('resiaddress_db') ~ '.STG.E2E_AUDIT_RULES')}}"
        ]
    )
}}

SELECT
    AUDITFLAG,
    COMPANYCODE,
    CUSTOMERTYPE,
    EVENTTYPE,
    EVENTTYPENAME,
    LOB,
    LOBNAME,
    MODIFIEDDATE,
    MODIFIEDUSER,
    SITEID,
    SITEIDCOMPANYCODEEVENTTYPELOB,
    to_number(to_char(current_timestamp(), 'YYYYMMDDHH24MISS')) as AUDIT_ID,
    current_date() as AUDIT_DATE
FROM STG.E2E_AUDIT_RULES