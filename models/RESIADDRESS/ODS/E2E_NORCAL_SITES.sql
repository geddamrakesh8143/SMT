{{
    config(
        materialized="incremental",
		unique_key=['SITE_ID','SITE_DESCRIPTION'],
		incremental_strategy='merge',
        pre_hook= "{{s3_to_snowflake(
                                                  var('ssot_bucket')
                                                , var('e2e_sites_folder')
                                                , '.*'
                                                , this
                                                , 'STG.E2E_NORCAL_SITES'
                                                , 'AUDIT_LOAD_DTM'
                                                , file_format={'null_if':['(None identified)','','(None Identified)']}
                                                , copy_options={'on_error':'SKIP_FILE'}
                                                ) 
                    }}",
        post_hook= "{{s3_archive('E2E_ARCHIVE/E2E_NORCAL_SITES/', 'E2E_NORCAL_SITES/')}}"
    )
}}

select distinct * 
from STG.E2E_NORCAL_SITES
