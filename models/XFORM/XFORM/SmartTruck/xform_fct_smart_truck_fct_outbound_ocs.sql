{{
    config(
        materialized = 'incremental',
        incremental_strategy='merge',
        unique_key = ["SMART_TRUCK_OUTBOUND_CUST_STOP_KEY" ],
        merge_exclude_columns = ['SITE_CD', 'DIM_CUST_AGRMT_KEY', '_LIBRARY_NAME', '_COMPANY_CD', '_CUST_NUM', 'CONTAINER_SERIAL_NO', 'LAT_NUM', 'LONG_NUM', 'SRVC_CUST_NAME', 'SRVC_ADDR1', 'SRVC_ADDR2', 'HOUSE_NUM', 'SRVC_ADDR_CITY_NAME', 'SRVC_ADDR_STATE_CD', 'SRVC_ADDR_ZIP_CD', '_SRVC_CD', 'LINE_ITEM_NUM', 'EQPMNT_DESCR', 'MATERIAL_CATEGORY', 'EQPMNT_CNT', 'SERVICE_DESCR', 'CUST_DIM_COLLECT_LOB_KEY', 'CREATE_DTM', 'MODIFY_DTM', 'DELETE_DTM', 'LOAD_VIEW_TYPE'],
        pre_hook = 'insert overwrite into {{this}} select * from {{ref("temp_xform_fct_smart_truck_fct_outbound_ocs")}}'
    ) 
}}

SELECT
        	SMART_TRUCK_OUTBOUND_CUST_STOP_KEY,
	SITE_CD,
	DIM_CUST_AGRMT_KEY,
	MAS_LIBRARY_NAME,
	MAS_COMPANY_CD,
	MAS_CUST_NUM,
	CONTAINER_SERIAL_NO,
	LAT_NUM,
	LONG_NUM,
	SRVC_CUST_NAME,
	SRVC_ADDR1,
	SRVC_ADDR2,
	HOUSE_NUM,
	SRVC_ADDR_CITY_NAME,
	SRVC_ADDR_STATE_CD,
	SRVC_ADDR_ZIP_CD,
	MAS_SRVC_CD,
	LINE_ITEM_NUM,
	EQPMNT_DESCR,
	MATERIAL_CATEGORY,
	EQPMNT_CNT,
	SERVICE_DESCR,
	CUST_DIM_COLLECT_LOB_KEY,
	CREATE_DTM,
	MODIFY_DTM,
	DELETE_DTM,
	LOAD_VIEW_TYPE
    FROM {{source('3rdeye_ods','smart_truck_outbound_cust_stop_load_vw_r_mart')}}