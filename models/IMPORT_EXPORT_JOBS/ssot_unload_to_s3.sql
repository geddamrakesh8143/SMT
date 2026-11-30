
{{
    config(
        materialized="table",
        post_hook= "{{export_table_to_s3_as_csv(
                                                  var('ssot_bucket')
                                                , var('ssot_folder')
                                                , 'ssot_sites'
                                                , source('resiaddress_stg', 'ssot_unload_to_s3')
                                                , add_timestamp_prefix=false
                                                , copy_options={'max_file_size': 5368706371} 
                                                ) 
                    }}"
    )
}}


select
    sitenumber
from {{ source('resiaddress_ods', 'srm_enabled_sites') }}