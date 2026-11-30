{{
    config(
        materialized="table"
    )
}}

{%- set columns = adapter.get_columns_in_relation(ref('contract_coded_values_vw')) -%}
{%- set order_key = 'CONTRACT_SUMMARY_DOCUMENT_RELATION_CD' -%}
{%- set agg_key = 'CONTRACT_RNK_ID' -%}
{%- set sort_order = 'desc nulls last' -%}

with resicontract_stg_contract_file_latest_vw as (
	select * from {{ ref('contract_file_latest_vw') }}
)

{% set query %}
	select distinct
		{%- for column in columns -%}
			{% if column.name == agg_key %}
				{{column.name}} {{- ',' if not loop.last -}}
			{% else %}
				FIRST_VALUE({{column.name}}) IGNORE NULLS OVER (PARTITION BY {{agg_key}} ORDER BY {{order_key}} {{sort_order}}) as {{column.name}} {{- ',' if not loop.last -}}
			{%- endif -%}
		{%- endfor -%}
{% endset %}



{{ query }}
from resicontract_stg_contract_file_latest_vw