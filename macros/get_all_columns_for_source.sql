{%- macro get_all_columns_for_source(source_table,prefix='',delimiter=',\n') -%}

{%- set columns = adapter.get_columns_in_relation(source_table) -%}

{%- set column_select -%}
		{%- for column in columns -%}
			{{prefix}}{{column.name}} {{- delimiter if not loop.last -}}
		{%- endfor -%}
{%- endset -%}


{{ column_select }}

{%- endmacro -%}