{{
    config(
        materialized="table",
        pre_hook= "{{import_s3_to_table(
                                                  var('cdm_bucket')
                                                , var('cdm_folder')
                                                , '.*'
                                                , this
                                                , 'CONTRACT_FILE'
                                                , true
                                                , 'AUDIT_LOAD_DTM'
                                                , file_format={'null_if':['(None identified)','','(None Identified)']}
                                                , copy_options={'on_error':'SKIP_FILE'}
                                                ) 
                    }}",
        post_hook= "{{ cdm_delta_update_land(this) }}"
    )
}}





with resicontract_ods_contract_file as (
	select * from {{ source('resicontract_ods','contract_file')}}
)

select
	audit_load_dtm,
	count(*) row_count,
	count_if(upper("[Contract Summary] Update Type") = 'UPDATE') update_type_cnt,
	count_if(upper("[Contract Summary] Update Type") = 'DELETE') delete_type_cnt,
	count_if(delete_dtm is not null) soft_deleted_cnt
from resicontract_ods_contract_file
group by audit_load_dtm
order by audit_load_dtm desc