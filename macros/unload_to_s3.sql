{% macro unload_to_s3(my_ext_unload_stage, folder, table) %}

    {{ log("Unloading data", True) }}
    {% call statement('unload_test', fetch_result=true, auto_begin=true) %}
	copy into @{{my_ext_unload_stage}}/{{folder}}
    from {{table}}
    overwrite = true
    {% endcall %}
    {{ log("Unloaded data", True) }}

{% endmacro %}