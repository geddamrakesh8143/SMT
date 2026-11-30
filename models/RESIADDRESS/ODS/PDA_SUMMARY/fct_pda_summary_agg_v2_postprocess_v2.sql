-- Final agg table for PDA process
/*
pre_hook= "
                     delete from {{ source('resiaddress_ods', 'fct_pda_summary_agg_v2') }}
                        where dim_address_key in (
                                                    select distinct dim_address_key from 
                                                            (
                                                                select dim_address_key
                                                                    ,count(distinct case when pda_type_desc ilike '%active%' then 'active' else 'suspect' end) 
                                                                from {{ source('resiaddress_ods', 'fct_pda_summary_agg_v2') }}
                                                                group by 1
                                                                having count(distinct case when pda_type_desc ilike '%active%' then 'active' else 'suspect' end) > 1
                                                            ) 
                                                ) and primary_key not ilike '%FU%'
                  ",
*/
{{
    config(
        materialized='table',
        pre_hook= "
                    {{
                        final_pda_validations(source('resiaddress_ods', 'fct_pda_summary_agg_v2'))
                    }}
                  ",
        post_hook = "
                        update {{ source('resiaddress_ods', 'fct_pda_summary_agg_v2') }} a
                        set a.LAST_MAS_NO = b.CUSTOMER_UNIQUE_NO
                            ,a.PDA_TYPE_DESC = CASE WHEN a.PDA_TYPE_DESC = 'Suspect Not Serviced' and ifnull(b.ROUTED_IND,'false') = 'true' THEN 'Active Not Serviced Routed'
                                                    WHEN a.PDA_TYPE_DESC = 'Suspect Not Serviced' and ifnull(b.ROUTED_IND,'false') = 'false' THEN 'Active Not Serviced Not Routed'
                                                    WHEN a.PDA_TYPE_DESC = 'Suspect' and ifnull(b.ROUTED_IND,'false') = 'true' THEN 'Active Serviced Routed'
                                                    WHEN a.PDA_TYPE_DESC = 'Suspect' and ifnull(b.ROUTED_IND,'false') = 'false' THEN 'Active Serviced not Routed'
                                                ELSE a.PDA_TYPE_DESC 
                                             END 
                            ,a.LOB = b.LOB
                            ,a.PARCEL_BUSINESS = b.PARCEL_BUSINESS
                            ,a.AGRMT_STATUS_CD = b.AGRMT_STATUS_CD
                            ,a.DIM_PRICING_CUST_CLASS_KEY = b.DIM_PRICING_CUST_CLASS_KEY
                            ,a.ACCOUNT_CANCEL_DATE = b.DATE_CANCELLED
                            ,a.ACCOUNT_CREATE_DATE = b.DATE_STARTED
                            ,a.ZONE_LAYER_NAME = b.ZONE_LAYER_NAME
                            ,a.PRIMARY_KEY = concat(a.PRIMARY_KEY,'FU')
                            ,a.CITYBILL_DELTA_IND = b.ROUTED_IND
                        from {{ source('resiaddress_ods', 'fct_pda_summary_agg_v2_postprocess_v2') }} b 
                        where a.dim_address_key = b.dim_address_key 
                        and a.zone_id = b.zone_id
                        and a.PDA_TYPE_DESC NOT ilike '%Active%'
        
                    "
    )
}}

WITH presentation_common_dim_cust_agrmt_vw as 

    (
        select * from {{ source('presentation_common', 'dim_cust_agrmt_vw') }}
),

resicontract_ods_mas_smarty_address_vw as (

    select * from {{ source('resicontract_ods', 'mas_smarty_address_vw') }}
),

resiaddress_ods_dim_cust_account_agg_x as (

    select * from {{ source('resiaddress_ods', 'dim_cust_account_agg_x') }}
),

RESIADDRESS_ODS_ADDRESS_MASTER_CLEANSED as (

    select * from {{ source('resiaddress_ods', 'address_master_cleansed') }} where source_id not in (select distinct wml_id from resiaddress_ods_dim_cust_account_agg_x)
),

RESICONTRACT_ODS_PDA_CORELOGIC as (

    select * from {{ source('resicontract_ods', 'pda_corelogic') }}
),

resiaddress_ods_parcel_zone as (

    select * from {{ source('resiaddress_ods', 'parcel_zone') }}
),

resiaddress_ods_fct_pda_summary_agg_v2 as (

    select * from  {{ source('resiaddress_ods', 'fct_pda_summary_agg_v2') }} 
),

resicontract_ods_geo_zone as (

    select * from {{ source('resicontract_ods', 'geo_zone') }}
),

cte AS (
    select   agmt.CUST_AGRMT_UNIQUE_NUM::string as customer_unique_no
            ,IFNULL(amc.STANDARD_ADDRESS,'')::string as ADDRESS 
            ,IFNULL(amc.ADDRESS_NUMBER,'')::string AS ADDRESS_NUMBER
            ,IFNULL(amc.STREET_NAME_PRE_DIRECTIONAL,'')::string AS STREET_NAME_PRE_DIRECTIONAL
            ,IFNULL(amc.STREET_NAME,'')::string AS STREET_NAME
            ,IFNULL(amc.STREET_NAME_POST_TYPE,'')::string AS STREET_NAME_POST_TYPE
            ,IFNULL(amc.OCCUPANCY_TYPE,'')::string AS OCCUPANCY_TYPE
            ,IFNULL(amc.OCCUPANCY_IDENTIFIER,'')::string AS OCCUPANCY_IDENTIFIER
            ,IFNULL(amc.PLACE_NAME,'')::string AS CITY
            ,IFNULL(amc.STATE_NAME,'')::string AS STATE_NAME
            ,IFNULL(amc.ZIP_CODE,'')::string AS ZIP_CODE
            ,IFNULL(smas.ROUTED_IND::string,'false')::string AS ROUTED_IND
            ,IFNULL(agmt.AGRMT_STATUS_CD,'') as  AGRMT_STATUS_CD
            ,CASE WHEN ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY)) IN ('Fran/Muni','FRNMUNIPAY ALL','FRAN\MUNI','ROUTING-FRN/MUN','FRAN/MUNI HOA','ROUTING-HOA','FRAN/MUNI-HOA','FRNMUNIPAY BASE','FRAN/MUNI') 
                                OR ltrim(rtrim(agmt.DIM_PRICING_CUST_CLASS_KEY)) IN ('Fran/Muni','FRNMUNIPAY ALL','FRAN\MUNI','ROUTING-FRN/MUN','FRAN/MUNI HOA','ROUTING-HOA','FRAN/MUNI-HOA','FRNMUNIPAY BASE','FRAN/MUNI','EXCLUSIVE-HOA')
                                OR UPPER(ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY))) like '%FRAN%' 
                                OR UPPER(ltrim(rtrim(agmt.DIM_PRICING_CUST_CLASS_KEY))) like '%FRAN%' THEN 'FRANCHISE'
                WHEN ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY)) IN ('OPEN MARKET-MST','Open Market','OPEN MARKET','Open Market-HOA','OPEN MARKET-HOA') 
                                OR ltrim(rtrim(agmt.DIM_PRICING_CUST_CLASS_KEY)) IN ('OPEN MARKET-MST','Open Market','OPEN MARKET','Open Market-HOA','OPEN MARKET-HOA','HOA')  
                                OR UPPER(ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY))) like '%OPEN%' 
                                OR UPPER(ltrim(rtrim(agmt.DIM_PRICING_CUST_CLASS_KEY))) like '%OPEN%' THEN 'OPEN MARKET' 
            ELSE ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY)) END as DIM_PRICING_CUST_CLASS_KEY
            ,case when agmt.START_DATE_DIM_KEY >= agmt.CANCEL_DATE_DIM_KEY THEN '9999-01-01' ELSE CANCEL_DATE_DIM_KEY END AS date_cancelled
            ,agmt.START_DATE_DIM_KEY as date_started
            ,pc.zone_id::string as corelogic_exists 
            ,pz.zone_id::string AS zone_id
            ,pz.ZONE_LAYER_NAME as ZONE_LAYER_NAME
            ,pz.wml_id::string AS wml_id
            ,amc.source_id::string  AS source_id
            ,amc.DIM_ADDRESS_KEY
            ,amc.DIM_BASE_ADDR_KEY
    from presentation_common_dim_cust_agrmt_vw  agmt
    left join resicontract_ods_mas_smarty_address_vw smas on smas.customer_unique_no = try_to_number(CUST_AGRMT_UNIQUE_NUM)
    left join RESIADDRESS_ODS_ADDRESS_MASTER_CLEANSED amc  
            ON EQUAL_NULL(amc.address_number,smas.address_number)
                    AND EQUAL_NULL(amc.street_name_pre_directional,smas.street_name_pre_directional)
                    AND EQUAL_NULL(amc.street_name,smas.street_name)
                    AND EQUAL_NULL(amc.street_name_post_type, smas.street_name_post_type)
                    AND EQUAL_NULL(amc.place_name,smas.place_name)
                    AND EQUAL_NULL(amc.state_name, smas.state_name)
                    AND CASE WHEN IFNULL(LTRIM(RTRIM(amc.OCCUPANCY_IDENTIFIER)),'') <> '' and IFNULL(LTRIM(RTRIM(smas.OCCUPANCY_IDENTIFIER)),'') <> '' then EQUAL_NULL(smas.OCCUPANCY_IDENTIFIER ,amc.OCCUPANCY_IDENTIFIER) ELSE 1=1 END
    LEFT JOIN (
                    SELECT WML_ID,ZONE_ID,LONGITUDE,LATITUDE FROM RESICONTRACT_ODS_PDA_CORELOGIC
                    QUALIFY ROW_NUMBER() OVER(PARTITION BY WML_ID ORDER BY WML_ID) = 1
                ) pc on pc.wml_id = amc.source_id   
            LEFT JOIN resiaddress_ods_parcel_zone pz on pz.wml_id = amc.source_id
    left join (select distinct last_mas_no from resiaddress_ods_fct_pda_summary_agg_v2 where pda_type_desc ilike '%Active%')  b on try_to_number(CUST_AGRMT_UNIQUE_NUM) = last_mas_no
    where last_mas_no is null and agmt.AGRMT_STATUS_CD ilike '%Active%' and (DIM_AGRMT_TYPE_KEY ilike '%FRN%' or DIM_AGRMT_TYPE_KEY ilike '%FRAN%') and pz.zone_layer_name = 'FRANCHISE' --and pc.wml_id is not null -- and amc.ADDRESS_NUMBER is not null
    union all   
    select agmt.CUST_AGRMT_UNIQUE_NUM::string as customer_unique_no
            ,IFNULL(amc.STANDARD_ADDRESS,'')::string as ADDRESS 
            ,IFNULL(amc.ADDRESS_NUMBER,'')::string AS ADDRESS_NUMBER
            ,IFNULL(amc.STREET_NAME_PRE_DIRECTIONAL,'')::string AS STREET_NAME_PRE_DIRECTIONAL
            ,IFNULL(amc.STREET_NAME,'')::string AS STREET_NAME
            ,IFNULL(amc.STREET_NAME_POST_TYPE,'')::string AS STREET_NAME_POST_TYPE
            ,IFNULL(amc.OCCUPANCY_TYPE,'')::string AS OCCUPANCY_TYPE
            ,IFNULL(amc.OCCUPANCY_IDENTIFIER,'')::string AS OCCUPANCY_IDENTIFIER
            ,IFNULL(amc.PLACE_NAME,'')::string AS CITY
            ,IFNULL(amc.STATE_NAME,'')::string AS STATE_NAME
            ,IFNULL(amc.ZIP_CODE,'')::string AS ZIP_CODE
            ,IFNULL(smas.ROUTED_IND::string,'false')::string AS ROUTED_IND
            ,IFNULL(agmt.AGRMT_STATUS_CD,'') as  AGRMT_STATUS_CD
            ,CASE WHEN ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY)) IN ('Fran/Muni','FRNMUNIPAY ALL','FRAN\MUNI','ROUTING-FRN/MUN','FRAN/MUNI HOA','ROUTING-HOA','FRAN/MUNI-HOA','FRNMUNIPAY BASE','FRAN/MUNI') 
                                OR ltrim(rtrim(agmt.DIM_PRICING_CUST_CLASS_KEY)) IN ('Fran/Muni','FRNMUNIPAY ALL','FRAN\MUNI','ROUTING-FRN/MUN','FRAN/MUNI HOA','ROUTING-HOA','FRAN/MUNI-HOA','FRNMUNIPAY BASE','FRAN/MUNI','EXCLUSIVE-HOA')
                                OR UPPER(ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY))) like '%FRAN%' 
                                OR UPPER(ltrim(rtrim(agmt.DIM_PRICING_CUST_CLASS_KEY))) like '%FRAN%' THEN 'FRANCHISE'
                WHEN ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY)) IN ('OPEN MARKET-MST','Open Market','OPEN MARKET','Open Market-HOA','OPEN MARKET-HOA') 
                                OR ltrim(rtrim(agmt.DIM_PRICING_CUST_CLASS_KEY)) IN ('OPEN MARKET-MST','Open Market','OPEN MARKET','Open Market-HOA','OPEN MARKET-HOA','HOA')  
                                OR UPPER(ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY))) like '%OPEN%' 
                                OR UPPER(ltrim(rtrim(agmt.DIM_PRICING_CUST_CLASS_KEY))) like '%OPEN%' THEN 'OPEN MARKET' 
            ELSE ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY)) END as DIM_PRICING_CUST_CLASS_KEY
            ,case when agmt.START_DATE_DIM_KEY >= agmt.CANCEL_DATE_DIM_KEY THEN '9999-01-01' ELSE CANCEL_DATE_DIM_KEY END AS date_cancelled
            ,agmt.START_DATE_DIM_KEY as date_started
            ,pc.zone_id::string as corelogic_exists 
            ,pz.zone_id::string AS zone_id
            ,pz.ZONE_LAYER_NAME as ZONE_LAYER_NAME
            ,pz.wml_id::string AS wml_id
            ,amc.source_id::string  AS source_id
            ,amc.DIM_ADDRESS_KEY
            ,amc.DIM_BASE_ADDR_KEY
    from presentation_common_dim_cust_agrmt_vw  agmt
    left join resicontract_ods_mas_smarty_address_vw smas on smas.customer_unique_no = try_to_number(CUST_AGRMT_UNIQUE_NUM)
    left join RESIADDRESS_ODS_ADDRESS_MASTER_CLEANSED amc   ON smas.dim_address_key = amc.dim_address_key
        LEFT JOIN (
                    SELECT WML_ID,ZONE_ID,LONGITUDE,LATITUDE FROM RESICONTRACT_ODS_PDA_CORELOGIC
                    QUALIFY ROW_NUMBER() OVER(PARTITION BY WML_ID ORDER BY WML_ID) = 1
                ) pc on pc.wml_id = amc.source_id   
        LEFT JOIN (select * from resiaddress_ods_parcel_zone pz where zone_layer_name = 'FRANCHISE') pz on pz.wml_id = amc.source_id
    left join (select distinct last_mas_no from resiaddress_ods_fct_pda_summary_agg_v2 where pda_type_desc ilike '%Active%')  b on try_to_number(CUST_AGRMT_UNIQUE_NUM) = last_mas_no
    where last_mas_no is null and agmt.AGRMT_STATUS_CD ilike '%Active%' and (DIM_AGRMT_TYPE_KEY ilike '%FRN%' or DIM_AGRMT_TYPE_KEY ilike '%FRAN%') -- and pc.wml_id is not null;  --and amc.ADDRESS_NUMBER is not null
)

SELECT  a.*,
        gz.lob
        ,gz.SOURCE_NAME as parcel_business 
FROM CTE a
join resicontract_ods_geo_zone gz on a.zone_id = gz.zone_id 
WHERE CORELOGIC_EXISTS IS NOT NULL and ADDRESS_NUMBER IS NOT NULL
qualify row_number() over(partition by dim_address_key order by dim_address_key)=1