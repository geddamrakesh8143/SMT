{{
    config(
        materialized="table",
    )
}}

select outbound_st_customer_stop_pkey
from
    (
        select
            nvl(
                outbound_st_customer_stop_pkey, 'zyx'
            ) as outbound_st_customer_stop_pkey,
            nvl(site_id, 'zyx') as site_id,
            nvl(customer_unique_no, 'xyz') as customer_unique_no,
            nvl(library_nm, 'zyx') as library_nm,
            nvl(compny, 'zyx') as compny,
            nvl(customer, -999) as customer,
            nvl(contserial, -999) as contserial,
            nvl(latitude, -999.99) as latitude,
            nvl(longitude, -999.99) as longitude,
            nvl(customer_name, 'zyx') as customer_name,
            nvl(address_line_1, 'zyx') as address_line_1,
            nvl(address_line_2, 'zyx') as address_line_2,
            trim(nvl(house_number, 'zyx')) as house_number,
            nvl(city, 'zyx') as city,
            nvl(state, 'zy') as state,
            nvl(zipcode, 'zyx') as zipcode,
            nvl(service_code, 'zyx') as service_code,
            nvl(service_unique_id, -999) as service_unique_id,
            nvl(eqdesc, 'zyx') as eqdesc,
            nvl(material_category, 'zyx') as material_category,
            nvl(service_quantity, -999) as service_quantity,
            nvl(service_desc, 'zyx') as service_desc,
            nvl(lob, 'z') as lob
        from {{ ref("xform_fct_smart_truck_stops_delta") }}
        where iud_action = 'UPDATE'
        minus

        select
            nvl(
                outbound_st_customer_stop_pkey, 'zyx'
            ) as outbound_st_customer_stop_pkey,
            nvl(site_id, 'zyx') as site_id,
            nvl(customer_unique_no, 'xyz') as customer_unique_no,
            nvl(library_nm, 'zyx') as library_nm,
            nvl(compny, 'zyx') as compny,
            nvl(customer, -999) as customer,
            nvl(contserial, -999) as contserial,
            nvl(latitude, -999.99) as latitude,
            nvl(longitude, -999.99) as longitude,
            nvl(customer_name, 'zyx') as customer_name,
            nvl(address_line_1, 'zyx') as address_line_1,
            nvl(address_line_2, 'zyx') as address_line_2,
            trim(nvl(house_number, 'zyx')) as house_number,
            nvl(city, 'zyx') as city,
            nvl(state, 'zy') as state,
            nvl(zipcode, 'zyx') as zipcode,
            nvl(service_code, 'zyx') as service_code,
            nvl(service_unique_id, -999) as service_unique_id,
            nvl(eqdesc, 'zyx') as eqdesc,
            nvl(material_category, 'zyx') as material_category,
            nvl(service_quantity, -999) as service_quantity,
            nvl(service_desc, 'zyx') as service_desc,
            nvl(lob, 'z') as lob
        from {{ source("3rdeye_ods", "outbound_st_customer_stop") }}
    )
