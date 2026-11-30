{% macro occurs_update_without_rfa(table_name,table_namex,table_namey) %}
    {% set sql -%}
        BEGIN TRANSACTION;
        update {{table_name}} a
                        set a.OCCURS = CASE WHEN b.OCCURS = 'W' THEN NULL 
                                            WHEN b.OCCURS = 'x1234' THEN '1234' 
                                       ELSE b.OCCURS END
                        from {{table_namex}} b 
                        where a.ACTIVE_FLG = 'Y' and a.zone_id = b.zone_id 
                        and CASE WHEN b.material_category  IN ('ORGANIC','YARD WASTE ORGANIC','ORGANIC YARD WASTE') THEN 'YWAS' 
                                 WHEN b.material_category  IN ('RECYCLABLE') THEN 'SSRY' END = a.material_type;
        
        UPDATE {{table_name}} a
        SET a.ACTIVE_FLG = 'N'
        FROM 
        (
        select b.* from (
                            select * from {{table_name}}
                                where zone_id in (
                                                    select distinct zone_id from {{table_namey}} 
                                                    where mas_master_bill_cmpny_cd is null and mas_master_bill_cust_num is null
                                                )
                        ) b 
        left join {{table_namex}} a
        ON a.zone_id = b.zone_id 
        and CASE WHEN a.material_category  IN ('ORGANIC','YARD WASTE ORGANIC','ORGANIC YARD WASTE') THEN 'YWAS' 
                WHEN a.material_category  IN ('RECYCLABLE') THEN 'SSRY' END = b.material_type
        WHERE b.Material_type <> 'MSW' and a.ZONE_ID is null and b.Active_flg = 'Y'
        ) b
        WHERE a.ZONE_ID = b.ZONE_ID 
        AND a.material_type = b.material_type;

        COMMIT;
    {%- endset %}

    {% do run_query(sql) %}
{% endmacro %}