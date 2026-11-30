{% macro final_pda_validations(table_name) %}
    {% set sql -%}
        BEGIN TRANSACTION;
        delete from {{table_name}} where dim_address_key in (
                                                    select distinct dim_address_key from 
                                                            (
                                                                select dim_address_key
                                                                    ,count(distinct case when pda_type_desc ilike '%active%' then 'active' else 'suspect' end) 
                                                                from {{table_name}}
                                                                group by 1
                                                                having count(distinct case when pda_type_desc ilike '%active%' then 'active' else 'suspect' end) > 1
                                                            ) 
                                                ) and primary_key not ilike '%FU%';

        delete from {{table_name}}
            where dim_address_key in (select distinct dim_address_key from 
                (
                        select v_suspects.wml_id, v_suspects.address, v_suspects.summary, v_suspects.pda_type_desc, v_suspects.source, 
                        v_actives.wml_id, v_actives.address, v_actives.summary, v_actives.pda_type_desc, v_actives.source ,v_suspects.dim_address_key
                        from {{table_name}} v_suspects
                        join {{table_name}} v_actives
                        on v_suspects.address_number = v_actives.address_number
                        and equal_null(v_suspects.street_name_pre_directional, v_actives.street_name_pre_directional)
                        and equal_null(v_suspects.street_name, v_actives.street_name)
                        and equal_null(v_suspects.street_name_post_type, v_actives.street_name_post_type)
                        and equal_null(v_suspects.occupancy_identifier, v_actives.occupancy_identifier)
                        and equal_null(v_suspects.state_name, v_actives.state_name)
                        and equal_null(v_suspects.zone_layer_name, v_actives.zone_layer_name)
                        where v_suspects.pda_type_desc like 'Suspect%'
                        and v_actives.pda_type_desc like 'Active%'
                        and haversine(v_suspects.service_lat, v_suspects.service_lon, v_actives.service_lat, v_actives.service_lon) < .5
                    )
                );
        COMMIT;
    {%- endset %}

    {% do run_query(sql) %}
{% endmacro %}