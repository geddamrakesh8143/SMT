{{
    config(
        materialized="table",
        post_hook="{{list_agg_distinct_values_merge(
										this,
										'CONTRACT_TXT_VALUES_VW',
										'CONTRACT_RNK_ID',
										'CONTRACT_SUMMARY_DOCUMENT_RELATION_CD',
										sort_order='asc',
										order_nulls='nulls last',
										delimiter='\\n\\n--AMENDED--\\n\\n'
										)
                    }}"
    )
}}

{%- set columns = get_all_columns_for_source(ref('contract_txt_values_vw'),prefix='\tnull as ') -%}

{%- set query -%}
	select
{{ columns }}
{%- endset -%}

with resicontract_stg_contract_file_latest_vw as (
	select * from {{ ref('contract_txt_values_vw') }}
)

{{ query }}