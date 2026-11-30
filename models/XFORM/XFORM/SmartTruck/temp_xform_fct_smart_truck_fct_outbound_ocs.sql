{{
    config(
        materialized="table",
    )
}}

with
    trans_smt36_000_commercial as (
        select
            smart_truck_outbound_cust_stop_key,
            site_cd,
            dim_cust_agrmt_key,
            mas_library_name,
            mas_company_cd,
            mas_cust_num,
            container_serial_no,
            lat_num,
            long_num,
            srvc_cust_name,
            srvc_addr1,
            srvc_addr2,
            house_num,
            srvc_addr_city_name,
            srvc_addr_state_cd,
            srvc_addr_zip_cd,
            mas_srvc_cd,
            line_item_num,
            eqpmnt_descr,
            material_category,
            eqpmnt_cnt,
            service_descr,
            cust_dim_collect_lob_key,
            create_dtm,
            modify_dtm,
            delete_dtm,
            load_view_type
        from {{ source("3rdeye_ods", "smart_truck_outbound_cust_stop_load_vw_c") }}

    ),
    trans_smt36_001_ocs_load as (
        select
            smart_truck_outbound_cust_stop_key,
            site_cd,
            dim_cust_agrmt_key,
            mas_library_name,
            mas_company_cd,
            mas_cust_num,
            container_serial_no,
            lat_num,
            long_num,
            srvc_cust_name,
            srvc_addr1,
            srvc_addr2,
            house_num,
            srvc_addr_city_name,
            srvc_addr_state_cd,
            srvc_addr_zip_cd,
            mas_srvc_cd,
            line_item_num,
            eqpmnt_descr,
            material_category,
            eqpmnt_cnt,
            service_descr,
            cust_dim_collect_lob_key,
            create_dtm,
            modify_dtm,
            delete_dtm,
            load_view_type
        from {{ source("3rdeye_ods", "smart_truck_outbound_cust_stop_load_vw_r") }}

    ),

    trans_smt36_002_comm_on_resi_routes as (
        select
            smart_truck_outbound_cust_stop_key,
            site_cd,
            dim_cust_agrmt_key,
            mas_library_name,
            mas_company_cd,
            mas_cust_num,
            container_serial_no,
            lat_num,
            long_num,
            srvc_cust_name,
            srvc_addr1,
            srvc_addr2,
            house_num,
            srvc_addr_city_name,
            srvc_addr_state_cd,
            srvc_addr_zip_cd,
            mas_srvc_cd,
            line_item_num,
            eqpmnt_descr,
            material_category,
            eqpmnt_cnt,
            service_descr,
            cust_dim_collect_lob_key,
            create_dtm,
            modify_dtm,
            delete_dtm,
            load_view_type
        from {{ source("3rdeye_ods", "smart_truck_outbound_cust_stop_resi_routes") }}

    )

select *
from trans_smt36_000_commercial
union all
select *
from trans_smt36_001_ocs_load
union all
select *
from trans_smt36_002_comm_on_resi_routes
