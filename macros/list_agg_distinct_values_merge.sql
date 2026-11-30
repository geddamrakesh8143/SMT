{% macro list_agg_distinct_values_merge(
	model,
	source_table,
	agg_key,
	order_key,
	sort_order='asc',
	order_nulls='nulls last',
	delimiter=', '
	) %}

{%- set columns = adapter.get_columns_in_relation(model) -%}
{%- set TRGT_TBL = model.database ~ '.' ~ model.schema ~ '.' ~ model.identifier -%}
{%- set SRC_TBL = model.database ~ '.' ~ model.schema ~ '.' ~ source_table -%}
{%- set excluded_columns = [agg_key,order_key] -%}

{%- set query -%}
		{%- for column in columns -%}
			{%- if column.name in excluded_columns -%}
                {%- continue -%}
            {%- else -%}
				MERGE INTO {{ TRGT_TBL }} TRGT
						USING (
							select
								"{{agg_key}}",
								listagg(null_if_lag_match, '{{delimiter}}')
									within group (
										order by "{{order_key}}" {{sort_order}} {{order_nulls}}
									) as "{{column.name}}"
							from (
								select
									"{{agg_key}}",
									"{{order_key}}",
									nullif(
										"{{column.name}}",
										lag("{{column.name}}") over (
                                            partition by "{{agg_key}}"
											order by "{{order_key}}" {{sort_order}}
										)
									) as null_if_lag_match
								from {{ SRC_TBL }}
							)
							group by "{{agg_key}}"
						) INPT
						ON INPT."{{agg_key}}" = TRGT."{{agg_key}}"
						WHEN matched AND TRUE then update
						SET TRGT."{{column.name}}" = INPT."{{column.name}}"
						WHEN not matched then insert (
							"{{agg_key}}",
							"{{column.name}}"
							)
						values (
							INPT."{{agg_key}}",
							INPT."{{column.name}}"
						)
			{%- endif -%}
        {{- ';' if not loop.last -}} 
		{%- endfor -%}
    {% endset %}

{{ query }}

{% endmacro %}