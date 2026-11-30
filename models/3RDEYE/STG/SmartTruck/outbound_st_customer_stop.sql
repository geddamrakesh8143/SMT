{{
    config(
        pre_hook="{{truncate_table(this)}}"
        
    )
}}
with
    cte as (
        select
            outbound_st_customer_stop_pkey,
            site_id,
            customer_unique_no,
            library_nm,
            compny,
            customer,
            contserial,
            latitude,
            longitude,
            customer_name,
            address_line_1,
            address_line_2,
            trim(house_number) as house_number,
            city,
            state,
            zipcode,
            service_code,
            service_unique_id,
            eqdesc,
            material_category,
            service_quantity,
            service_desc,
            lob,
            create_dtm,
            modify_dtm,
            delete_dtm,
            iud_action,
            audit_id,
            load_view_type
        from
            (
                (
                    select
                        outbound_st_customer_stop_pkey,
                        site_id,
                        customer_unique_no,
                        library_nm,
                        compny,
                        customer,
                        contserial,
                        latitude,
                        longitude,
                        customer_name,
                        address_line_1,
                        address_line_2,
                        house_number,
                        city,
                        state,
                        zipcode,
                        service_code,
                        service_unique_id,
                        eqdesc,
                        material_category,
                        service_quantity,
                        service_desc,
                        lob,
                        create_dtm,
                        null as modify_dtm,
                        null as delete_dtm,
                        'INSERT' as iud_action,
                        audit_id,
                        load_view_type
                    from {{ ref("xform_fct_smart_truck_stops_delta") }}
                    where iud_action = 'INSERT'
                )

                union

                (
                    select
                        a.outbound_st_customer_stop_pkey,
                        a.site_id,
                        a.customer_unique_no,
                        a.library_nm,
                        a.compny,
                        a.customer,
                        a.contserial,
                        a.latitude,
                        a.longitude,
                        a.customer_name,
                        a.address_line_1,
                        a.address_line_2,
                        a.house_number,
                        a.city,
                        a.state,
                        a.zipcode,
                        a.service_code,
                        a.service_unique_id,
                        a.eqdesc,
                        a.material_category,
                        a.service_quantity,
                        a.service_desc,
                        a.lob,
                        a.create_dtm,
                        a.modify_dtm,
                        null as delete_dtm,
                        'UPDATE' as iud_action,
                        a.audit_id,
                        a.load_view_type
                    from {{ ref("xform_fct_smart_truck_stops_delta") }} a
                    inner join
                        {{ ref("xform_fct_smart_truck_stops_true_updated_ids") }} b
                        on a.outbound_st_customer_stop_pkey
                        = b.outbound_st_customer_stop_pkey
                )

                union

                (
                    select
                        outbound_st_customer_stop_pkey,
                        site_id,
                        customer_unique_no,
                        library_nm,
                        compny,
                        customer,
                        contserial,
                        latitude,
                        longitude,
                        customer_name,
                        address_line_1,
                        address_line_2,
                        house_number,
                        city,
                        state,
                        zipcode,
                        service_code,
                        service_unique_id,
                        eqdesc,
                        material_category,
                        service_quantity,
                        service_desc,
                        lob,
                        create_dtm,
                        modify_dtm,
                        delete_dtm,
                        'DELETE' as iud_action,
                        audit_id,
                        load_view_type
                    from {{ ref("xform_fct_smart_truck_stops_delta") }}
                    where iud_action = 'DELETE'
                )
            )
    )

select

    outbound_st_customer_stop_pkey::varchar(100) as outbound_st_customer_stop_pkey,
    site_id,
    customer_unique_no::varchar(100) as customer_unique_no,
    library_nm::varchar(30) as library_nm,
    compny,
    customer,
    contserial,
    latitude,
    longitude,
    customer_name::varchar(50) as customer_name,
    address_line_1::varchar(53) as address_line_1,
    address_line_2,
    house_number,
    city,
    state,
    zipcode,
    service_code,
    service_unique_id,
    eqdesc,
    material_category,
    service_quantity,
    service_desc,
    lob::varchar(1) as lob,
    create_dtm,
    modify_dtm,
    delete_dtm,
    iud_action::varchar(50) as iud_action,
    audit_id,
    load_view_type

from cte
qualify row_number() over(partition by outbound_st_customer_stop_pkey order by outbound_st_customer_stop_pkey)=1
