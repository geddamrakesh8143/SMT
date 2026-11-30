

{{
    config(
        materialized='table'
    )
}}

with mas_ods_customer as (

    select * from  {{ ref('ODS_CUSTOMER') }}
  
),

presentation_common_dim_cust_agrmt_vw as (

    select * from {{ ref('COMMON_DIM_CUST_AGRMT_VW') }}
  
),

resiaddress_ods_address_master_cleansed as (

    select * from  {{ source('resiaddress_ods', 'address_master_cleansed') }}
  
),

resiaddress_ods_parcel_zone as (

    select * from {{ ref('ODS_PARCEL_ZONE') }}
  
),

resicontract_ods_geo_zone as (

    select * from {{ ref('ODS_GEO_ZONE') }}
  
),

resicontract_ods_mas_smarty_address_vw as (

    select * from  {{ source('resicontract_ods', 'mas_smarty_address_vw') }}
),

resicontract_ods_pda_corelogic as (

    select * from {{ ref('ODS_PDA_CORELOGIC') }}
)

select a.address_number,
       a.street_name_pre_directional,
       a.street_name,
       a.street_name_post_type,
       a.place_name,
       a.state_name,
       a.occupancy_type,
       a.occupancy_identifier,
       a.price_grouping,
       a.date_cancelled,
       a.date_started,
       a.status_code_6,
       a.status_code_7,
       a.status_code_8,
       a.status_code_9,
       a.status_code_10,
       a.company,
       a.customer_no,
       a.library,
       a.DIM_PRICING_CUST_CLASS_KEY,
       a.wml_id,
       a.routed_ind,
       a.LAST_MAS_NO,
       a.AGRMT_STATUS_CD,
       a.zone_ID,
       a.parcel_zone,
       a.LOB,
       a.SOURCE_NAME,
       a.LOB_NM,
       a.DIM_ADDRESS_KEY,
       a.DIM_BASE_ADDR_KEY
 from
(
select DISTINCT 
       a.address_number,
       a.street_name_pre_directional,
       a.street_name,
       a.street_name_post_type,
       a.place_name,
       a.state_name,
       a.occupancy_type,
       a.occupancy_identifier,
       a.price_grouping,
       a.date_cancelled,
       a.date_started,
       a.status_code_6,
       a.status_code_7,
       a.status_code_8,
       a.status_code_9,
       a.status_code_10,
       a.company,
       a.customer_no,
       a.library,
       a.DIM_PRICING_CUST_CLASS_KEY,
       a.wml_id,
       a.routed_ind,
       a.LAST_MAS_NO,
       a.AGRMT_STATUS_CD,
       pz.zone_ID,
       pz.zone_layer_name as parcel_zone,
       gz.LOB,
       gz.SOURCE_NAME,
       LOB_NM,
       case when pz.zone_layer_name  = a.DIM_PRICING_CUST_CLASS_KEY THEN 1 else 0 END as counter,
       a.DIM_ADDRESS_KEY,
       a.DIM_BASE_ADDR_KEY
FROM
(
    SELECT * 
    FROM
    (
            -- Bring all single family and part of multi-family data
            SELECT
                DISTINCT
                        IFNULL(amc.address_number,'') as address_number,
                        IFNULL(amc.street_name_pre_directional,'') as street_name_pre_directional,
                        IFNULL(amc.street_name,'') as street_name,
                        IFNULL(amc.street_name_post_type,'') as street_name_post_type,
                        IFNULL(amc.place_name,'') as place_name,
                        IFNULL(amc.state_name,'') as state_name,
                        IFNULL(amc.occupancy_type,'') as occupancy_type,
                        IFNULL(amc.occupancy_identifier,'') as occupancy_identifier,
                        IFNULL(mas.price_grouping,'') as price_grouping,
                        /*mas.date_cancelled,
                        mas.date_started,*/
                        case when agmt.START_DATE_DIM_KEY >= agmt.CANCEL_DATE_DIM_KEY THEN '9999-01-01' ELSE CANCEL_DATE_DIM_KEY END AS date_cancelled,
                        agmt.START_DATE_DIM_KEY as date_started,
                        mas.status_code_6,
                        mas.status_code_7,
                        mas.status_code_8,
                        mas.status_code_9,
                        mas.status_code_10,
                        mas.company,
                        mas.customer_no,
                        mas.library,
                        mas.CUSTOMER_UNIQUE_NO as LAST_MAS_NO,
                        /*CASE WHEN UPPER(agmt.AGRMT_STATUS_CD) IN ('CANCELLED','PNDNGCAN','WRTOFFCAN','BNKPCYCAN','CUTOFFCAN') 
                            THEN UPPER(agmt.AGRMT_STATUS_CD) ELSE '' END as AGRMT_STATUS_CD,
                        */
                        IFNULL(agmt.AGRMT_STATUS_CD,'') as AGRMT_STATUS_CD,
                        CASE WHEN ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY)) IN ('Fran/Muni','FRNMUNIPAY ALL','FRAN\MUNI','ROUTING-FRN/MUN','FRAN/MUNI HOA','ROUTING-HOA','FRAN/MUNI-HOA','FRNMUNIPAY BASE','FRAN/MUNI') 
                                OR ltrim(rtrim(agmt.DIM_PRICING_CUST_CLASS_KEY)) IN ('Fran/Muni','FRNMUNIPAY ALL','FRAN\MUNI','ROUTING-FRN/MUN','FRAN/MUNI HOA','ROUTING-HOA','FRAN/MUNI-HOA','FRNMUNIPAY BASE','FRAN/MUNI','EXCLUSIVE-HOA')
                                OR UPPER(ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY))) like '%FRAN%' 
                                OR UPPER(ltrim(rtrim(agmt.DIM_PRICING_CUST_CLASS_KEY))) like '%FRAN%' THEN 'FRANCHISE'
                            WHEN ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY)) IN ('OPEN MARKET-MST','Open Market','OPEN MARKET','Open Market-HOA','OPEN MARKET-HOA') 
                                OR ltrim(rtrim(agmt.DIM_PRICING_CUST_CLASS_KEY)) IN ('OPEN MARKET-MST','Open Market','OPEN MARKET','Open Market-HOA','OPEN MARKET-HOA','HOA')  
                                OR UPPER(ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY))) like '%OPEN%' 
                                OR UPPER(ltrim(rtrim(agmt.DIM_PRICING_CUST_CLASS_KEY))) like '%OPEN%' THEN 'OPEN MARKET' 
                            ELSE ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY)) END as DIM_PRICING_CUST_CLASS_KEY,
                        amc.source_id as wml_id,
                        CASE WHEN mas.DATE_CANCELLED <= mas.DATE_STARTED THEN 'ACTIVE' 
                            WHEN mas.DATE_CANCELLED > mas.DATE_STARTED THEN 'CANCELLED' 
                            ELSE '' END AS ACCOUNT_STATUS,
                        CASE WHEN mas.DATE_CANCELLED < mas.DATE_STARTED THEN  '9999-01-01'
                            WHEN mas.DATE_CANCELLED >= mas.DATE_STARTED THEN  mas.DATE_CANCELLED
                            ELSE '0001-01-01' END AS ACCOUNT_CANCELLED,
                        IFNULL(smas.routed_ind,'FALSE') as routed_ind,
                        IFNULL(agmt.LOB_NM,'') as LOB_NM,
                        amc.DIM_ADDRESS_KEY,
                        amc.DIM_BASE_ADDR_KEY
            FROM RESIADDRESS_ODS_ADDRESS_MASTER_CLEANSED amc 
            LEFT JOIN (
                    SELECT WML_ID,ZONE_ID,LONGITUDE,LATITUDE FROM RESICONTRACT_ODS_PDA_CORELOGIC
                    QUALIFY ROW_NUMBER() OVER(PARTITION BY WML_ID ORDER BY WML_ID) = 1
                ) pc on pc.wml_id = amc.source_id
            LEFT JOIN RESICONTRACT_ODS_MAS_SMARTY_ADDRESS_VW smas 
                    ON EQUAL_NULL(IFNULL(LTRIM(RTRIM(amc.address_number)),''), IFNULL(LTRIM(RTRIM(smas.address_number)),''))
                        AND EQUAL_NULL(IFNULL(LTRIM(RTRIM(amc.street_name_pre_directional)),''), IFNULL(LTRIM(RTRIM(smas.street_name_pre_directional)),''))
                        AND EQUAL_NULL(IFNULL(LTRIM(RTRIM(amc.street_name)),''), IFNULL(LTRIM(RTRIM(smas.street_name)),''))
                        AND EQUAL_NULL(IFNULL(LTRIM(RTRIM(amc.street_name_post_type)),''), IFNULL(LTRIM(RTRIM(smas.street_name_post_type)),''))
                        AND EQUAL_NULL(IFNULL(LTRIM(RTRIM(amc.place_name)),''), IFNULL(LTRIM(RTRIM(smas.place_name)),''))
                        AND EQUAL_NULL(IFNULL(LTRIM(RTRIM(amc.state_name)),''), IFNULL(LTRIM(RTRIM(smas.state_name)),''))
                    --  AND CASE WHEN IFNULL(amc.OCCUPANCY_TYPE,'') <> '' and IFNULL(smas.OCCUPANCY_TYPE,'') <> '' then ( EQUAL_NULL(IFNULL(amc.OCCUPANCY_TYPE,''), IFNULL(smas.OCCUPANCY_TYPE,''))) ELSE 1=1 END
                        AND CASE WHEN IFNULL(LTRIM(RTRIM(amc.OCCUPANCY_IDENTIFIER)),'') <> '' and IFNULL(LTRIM(RTRIM(smas.OCCUPANCY_IDENTIFIER)),'') <> '' then ( EQUAL_NULL(IFNULL(LTRIM(RTRIM(smas.OCCUPANCY_IDENTIFIER)),'') , IFNULL(LTRIM(RTRIM(amc.OCCUPANCY_IDENTIFIER)),''))) ELSE 1=1 END
            LEFT JOIN MAS_ODS_CUSTOMER mas ON mas.CUSTOMER_UNIQUE_NO = smas.CUSTOMER_UNIQUE_NO
            LEFT JOIN PRESENTATION_COMMON_DIM_CUST_AGRMT_VW  agmt ON TRY_TO_NUMBER(agmt.CUST_AGRMT_UNIQUE_NUM) = TRY_TO_NUMBER(smas.CUSTOMER_UNIQUE_NO)
            WHERE UPPER(agmt.AGRMT_STATUS_CD) NOT IN ('CANCELLED','WRTOFFCAN','BNKPCYCAN','CUTOFFCAN') and mas.CUSTOMER_ID <> '0' 
            UNION 
            --Bring remaining multi-family addresses and customer_numbers
            SELECT
                DISTINCT
                        IFNULL(amc.address_number,'') as address_number,
                        IFNULL(amc.street_name_pre_directional,'') as street_name_pre_directional,
                        IFNULL(amc.street_name,'') as street_name,
                        IFNULL(amc.street_name_post_type,'') as street_name_post_type,
                        IFNULL(amc.place_name,'') as place_name,
                        IFNULL(amc.state_name,'') as state_name,
                        IFNULL(amc.occupancy_type,'') as occupancy_type,
                        IFNULL(amc.occupancy_identifier,'') as occupancy_identifier,
                        IFNULL(mas.price_grouping,'') as price_grouping,
                        case when agmt.START_DATE_DIM_KEY >= agmt.CANCEL_DATE_DIM_KEY THEN '9999-01-01' ELSE CANCEL_DATE_DIM_KEY END AS date_cancelled,
                        agmt.START_DATE_DIM_KEY as date_started,
                        mas.status_code_6,
                        mas.status_code_7,
                        mas.status_code_8,
                        mas.status_code_9,
                        mas.status_code_10,
                        mas.company,
                        mas.customer_no,
                        mas.library,
                        mas.CUSTOMER_UNIQUE_NO as LAST_MAS_NO,
                        IFNULL(agmt.AGRMT_STATUS_CD,'') as AGRMT_STATUS_CD,
                        CASE WHEN ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY)) IN ('Fran/Muni','FRNMUNIPAY ALL','FRAN\MUNI','ROUTING-FRN/MUN','FRAN/MUNI HOA','ROUTING-HOA','FRAN/MUNI-HOA','FRNMUNIPAY BASE','FRAN/MUNI') 
                                OR ltrim(rtrim(agmt.DIM_PRICING_CUST_CLASS_KEY)) IN ('Fran/Muni','FRNMUNIPAY ALL','FRAN\MUNI','ROUTING-FRN/MUN','FRAN/MUNI HOA','ROUTING-HOA','FRAN/MUNI-HOA','FRNMUNIPAY BASE','FRAN/MUNI')
                                OR UPPER(ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY))) like '%FRAN%' 
                                OR UPPER(ltrim(rtrim(agmt.DIM_PRICING_CUST_CLASS_KEY))) like '%FRAN%' THEN 'FRANCHISE'
                            WHEN ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY)) IN ('OPEN MARKET-MST','Open Market','OPEN MARKET','Open Market-HOA','OPEN MARKET-HOA') 
                                OR ltrim(rtrim(agmt.DIM_PRICING_CUST_CLASS_KEY)) IN ('OPEN MARKET-MST','Open Market','OPEN MARKET','Open Market-HOA','OPEN MARKET-HOA','HOA')  
                                OR UPPER(ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY))) like '%OPEN%' 
                                OR UPPER(ltrim(rtrim(agmt.DIM_PRICING_CUST_CLASS_KEY))) like '%OPEN%' THEN 'OPEN MARKET' 
                            ELSE ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY)) END as DIM_PRICING_CUST_CLASS_KEY,
                        amc.source_id as wml_id,
                        CASE WHEN mas.DATE_CANCELLED <= mas.DATE_STARTED THEN 'ACTIVE' 
                            WHEN mas.DATE_CANCELLED > mas.DATE_STARTED THEN 'CANCELLED' 
                            ELSE '' END AS ACCOUNT_STATUS,
                        CASE WHEN mas.DATE_CANCELLED < mas.DATE_STARTED THEN  '9999-01-01'
                            WHEN mas.DATE_CANCELLED >= mas.DATE_STARTED THEN  mas.DATE_CANCELLED
                            ELSE '0001-01-01' END AS ACCOUNT_CANCELLED,
                        IFNULL(smas.routed_ind,'FALSE') as routed_ind,
                        IFNULL(agmt.LOB_NM,'') as LOB_NM,
                        amc.DIM_ADDRESS_KEY,
                        amc.DIM_BASE_ADDR_KEY
                        FROM RESIADDRESS_ODS_ADDRESS_MASTER_CLEANSED amc 
            LEFT JOIN (
                    SELECT WML_ID,ZONE_ID,LONGITUDE,LATITUDE FROM RESICONTRACT_ODS_PDA_CORELOGIC
                    QUALIFY ROW_NUMBER() OVER(PARTITION BY WML_ID ORDER BY WML_ID) = 1
                ) pc on pc.wml_id = amc.source_id
            LEFT JOIN RESICONTRACT_ODS_MAS_SMARTY_ADDRESS_VW smas
                    ON EQUAL_NULL(IFNULL(LTRIM(RTRIM(amc.address_number)),''), IFNULL(LTRIM(RTRIM(smas.address_number)),''))
                        AND EQUAL_NULL(IFNULL(LTRIM(RTRIM(amc.street_name_pre_directional)),''), IFNULL(LTRIM(RTRIM(smas.street_name_pre_directional)),''))
                        AND EQUAL_NULL(IFNULL(LTRIM(RTRIM(amc.street_name)),''), IFNULL(LTRIM(RTRIM(smas.street_name)),''))
                        AND EQUAL_NULL(IFNULL(LTRIM(RTRIM(amc.street_name_post_type)),''), IFNULL(LTRIM(RTRIM(smas.street_name_post_type)),''))
                        AND EQUAL_NULL(IFNULL(LTRIM(RTRIM(amc.place_name)),''), IFNULL(LTRIM(RTRIM(smas.place_name)),''))
                        AND EQUAL_NULL(IFNULL(LTRIM(RTRIM(amc.state_name)),''), IFNULL(LTRIM(RTRIM(smas.state_name)),''))
            LEFT JOIN MAS_ODS_CUSTOMER mas ON mas.CUSTOMER_UNIQUE_NO = smas.CUSTOMER_UNIQUE_NO
            LEFT JOIN PRESENTATION_COMMON_DIM_CUST_AGRMT_VW  agmt ON TRY_TO_NUMBER(agmt.CUST_AGRMT_UNIQUE_NUM) = TRY_TO_NUMBER(smas.CUSTOMER_UNIQUE_NO)
            WHERE UPPER(agmt.AGRMT_STATUS_CD) NOT IN ('CANCELLED','WRTOFFCAN','BNKPCYCAN','CUTOFFCAN') and mas.CUSTOMER_ID <> '0' 
            --Dim_address_key
            UNION 
            SELECT
                DISTINCT
                        IFNULL(amc.address_number,'') as address_number,
                        IFNULL(amc.street_name_pre_directional,'') as street_name_pre_directional,
                        IFNULL(amc.street_name,'') as street_name,
                        IFNULL(amc.street_name_post_type,'') as street_name_post_type,
                        IFNULL(amc.place_name,'') as place_name,
                        IFNULL(amc.state_name,'') as state_name,
                        IFNULL(amc.occupancy_type,'') as occupancy_type,
                        IFNULL(amc.occupancy_identifier,'') as occupancy_identifier,
                        IFNULL(mas.price_grouping,'') as price_grouping,
                        case when agmt.START_DATE_DIM_KEY >= agmt.CANCEL_DATE_DIM_KEY THEN '9999-01-01' ELSE CANCEL_DATE_DIM_KEY END AS date_cancelled,
                        agmt.START_DATE_DIM_KEY as date_started,
                        mas.status_code_6,
                        mas.status_code_7,
                        mas.status_code_8,
                        mas.status_code_9,
                        mas.status_code_10,
                        mas.company,
                        mas.customer_no,
                        mas.library,
                        mas.CUSTOMER_UNIQUE_NO as LAST_MAS_NO,
                        IFNULL(agmt.AGRMT_STATUS_CD,'') as AGRMT_STATUS_CD,
                        CASE WHEN ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY)) IN ('Fran/Muni','FRNMUNIPAY ALL','FRAN\MUNI','ROUTING-FRN/MUN','FRAN/MUNI HOA','ROUTING-HOA','FRAN/MUNI-HOA','FRNMUNIPAY BASE','FRAN/MUNI') 
                                OR ltrim(rtrim(agmt.DIM_PRICING_CUST_CLASS_KEY)) IN ('Fran/Muni','FRNMUNIPAY ALL','FRAN\MUNI','ROUTING-FRN/MUN','FRAN/MUNI HOA','ROUTING-HOA','FRAN/MUNI-HOA','FRNMUNIPAY BASE','FRAN/MUNI')
                                OR UPPER(ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY))) like '%FRAN%' 
                                OR UPPER(ltrim(rtrim(agmt.DIM_PRICING_CUST_CLASS_KEY))) like '%FRAN%' THEN 'FRANCHISE'
                            WHEN ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY)) IN ('OPEN MARKET-MST','Open Market','OPEN MARKET','Open Market-HOA','OPEN MARKET-HOA') 
                                OR ltrim(rtrim(agmt.DIM_PRICING_CUST_CLASS_KEY)) IN ('OPEN MARKET-MST','Open Market','OPEN MARKET','Open Market-HOA','OPEN MARKET-HOA','HOA')  
                                OR UPPER(ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY))) like '%OPEN%' 
                                OR UPPER(ltrim(rtrim(agmt.DIM_PRICING_CUST_CLASS_KEY))) like '%OPEN%' THEN 'OPEN MARKET' 
                            ELSE ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY)) END as DIM_PRICING_CUST_CLASS_KEY,
                        amc.source_id as wml_id,
                        CASE WHEN mas.DATE_CANCELLED <= mas.DATE_STARTED THEN 'ACTIVE' 
                            WHEN mas.DATE_CANCELLED > mas.DATE_STARTED THEN 'CANCELLED' 
                            ELSE '' END AS ACCOUNT_STATUS,
                        CASE WHEN mas.DATE_CANCELLED < mas.DATE_STARTED THEN  '9999-01-01'
                            WHEN mas.DATE_CANCELLED >= mas.DATE_STARTED THEN  mas.DATE_CANCELLED
                            ELSE '0001-01-01' END AS ACCOUNT_CANCELLED,
                        IFNULL(smas.routed_ind,'FALSE') as routed_ind,
                        IFNULL(agmt.LOB_NM,'') as LOB_NM,
                        amc.DIM_ADDRESS_KEY,
                        amc.DIM_BASE_ADDR_KEY
                        FROM RESIADDRESS_ODS_ADDRESS_MASTER_CLEANSED amc 
            LEFT JOIN (
                    SELECT WML_ID,ZONE_ID,LONGITUDE,LATITUDE FROM RESICONTRACT_ODS_PDA_CORELOGIC
                    QUALIFY ROW_NUMBER() OVER(PARTITION BY WML_ID ORDER BY WML_ID) = 1
                ) pc on pc.wml_id = amc.source_id
            LEFT JOIN RESICONTRACT_ODS_MAS_SMARTY_ADDRESS_VW smas  ON smas.DIM_ADDRESS_KEY = amc.DIM_ADDRESS_KEY
            LEFT JOIN MAS_ODS_CUSTOMER mas ON mas.CUSTOMER_UNIQUE_NO = smas.CUSTOMER_UNIQUE_NO
            LEFT JOIN PRESENTATION_COMMON_DIM_CUST_AGRMT_VW  agmt ON TRY_TO_NUMBER(agmt.CUST_AGRMT_UNIQUE_NUM) = TRY_TO_NUMBER(smas.CUSTOMER_UNIQUE_NO)
            WHERE UPPER(agmt.AGRMT_STATUS_CD) NOT IN ('CANCELLED','WRTOFFCAN','BNKPCYCAN','CUTOFFCAN') 
            and mas.CUSTOMER_ID <> '0' and IFNULL(smas.DIM_ADDRESS_KEY,'') <> '' and  IFNULL(amc.DIM_ADDRESS_KEY,'')<>''
            UNION 
            SELECT
                DISTINCT
                        IFNULL(amc.address_number,'') as address_number,
                        IFNULL(amc.street_name_pre_directional,'') as street_name_pre_directional,
                        IFNULL(amc.street_name,'') as street_name,
                        IFNULL(amc.street_name_post_type,'') as street_name_post_type,
                        IFNULL(amc.place_name,'') as place_name,
                        IFNULL(amc.state_name,'') as state_name,
                        IFNULL(amc.occupancy_type,'') as occupancy_type,
                        IFNULL(amc.occupancy_identifier,'') as occupancy_identifier,
                        IFNULL(mas.price_grouping,'') as price_grouping,
                        case when agmt.START_DATE_DIM_KEY >= agmt.CANCEL_DATE_DIM_KEY THEN '9999-01-01' ELSE CANCEL_DATE_DIM_KEY END AS date_cancelled,
                        agmt.START_DATE_DIM_KEY as date_started,
                        mas.status_code_6,
                        mas.status_code_7,
                        mas.status_code_8,
                        mas.status_code_9,
                        mas.status_code_10,
                        mas.company,
                        mas.customer_no,
                        mas.library,
                        mas.CUSTOMER_UNIQUE_NO as LAST_MAS_NO,
                        IFNULL(agmt.AGRMT_STATUS_CD,'') as AGRMT_STATUS_CD,
                        CASE WHEN ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY)) IN ('Fran/Muni','FRNMUNIPAY ALL','FRAN\MUNI','ROUTING-FRN/MUN','FRAN/MUNI HOA','ROUTING-HOA','FRAN/MUNI-HOA','FRNMUNIPAY BASE','FRAN/MUNI') 
                                OR ltrim(rtrim(agmt.DIM_PRICING_CUST_CLASS_KEY)) IN ('Fran/Muni','FRNMUNIPAY ALL','FRAN\MUNI','ROUTING-FRN/MUN','FRAN/MUNI HOA','ROUTING-HOA','FRAN/MUNI-HOA','FRNMUNIPAY BASE','FRAN/MUNI')
                                OR UPPER(ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY))) like '%FRAN%' 
                                OR UPPER(ltrim(rtrim(agmt.DIM_PRICING_CUST_CLASS_KEY))) like '%FRAN%' THEN 'FRANCHISE'
                            WHEN ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY)) IN ('OPEN MARKET-MST','Open Market','OPEN MARKET','Open Market-HOA','OPEN MARKET-HOA') 
                                OR ltrim(rtrim(agmt.DIM_PRICING_CUST_CLASS_KEY)) IN ('OPEN MARKET-MST','Open Market','OPEN MARKET','Open Market-HOA','OPEN MARKET-HOA','HOA')  
                                OR UPPER(ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY))) like '%OPEN%' 
                                OR UPPER(ltrim(rtrim(agmt.DIM_PRICING_CUST_CLASS_KEY))) like '%OPEN%' THEN 'OPEN MARKET' 
                            ELSE ltrim(rtrim(agmt.DIM_AGRMT_TYPE_KEY)) END as DIM_PRICING_CUST_CLASS_KEY,
                        amc.source_id as wml_id,
                        CASE WHEN mas.DATE_CANCELLED <= mas.DATE_STARTED THEN 'ACTIVE' 
                            WHEN mas.DATE_CANCELLED > mas.DATE_STARTED THEN 'CANCELLED' 
                            ELSE '' END AS ACCOUNT_STATUS,
                        CASE WHEN mas.DATE_CANCELLED < mas.DATE_STARTED THEN  '9999-01-01'
                            WHEN mas.DATE_CANCELLED >= mas.DATE_STARTED THEN  mas.DATE_CANCELLED
                            ELSE '0001-01-01' END AS ACCOUNT_CANCELLED,
                        IFNULL(smas.routed_ind,'FALSE') as routed_ind,
                        IFNULL(agmt.LOB_NM,'') as LOB_NM,
                        amc.DIM_ADDRESS_KEY,
                        amc.DIM_BASE_ADDR_KEY
                        FROM RESIADDRESS_ODS_ADDRESS_MASTER_CLEANSED amc 
            LEFT JOIN (
                    SELECT WML_ID,ZONE_ID,LONGITUDE,LATITUDE FROM RESICONTRACT_ODS_PDA_CORELOGIC
                    QUALIFY ROW_NUMBER() OVER(PARTITION BY WML_ID ORDER BY WML_ID) = 1
                ) pc on pc.wml_id = amc.source_id
            LEFT JOIN RESICONTRACT_ODS_MAS_SMARTY_ADDRESS_VW smas  ON smas.DIM_BASE_ADDR_KEY = amc.DIM_BASE_ADDR_KEY
            LEFT JOIN MAS_ODS_CUSTOMER mas ON mas.CUSTOMER_UNIQUE_NO = smas.CUSTOMER_UNIQUE_NO
            LEFT JOIN PRESENTATION_COMMON_DIM_CUST_AGRMT_VW  agmt ON TRY_TO_NUMBER(agmt.CUST_AGRMT_UNIQUE_NUM) = TRY_TO_NUMBER(smas.CUSTOMER_UNIQUE_NO)
            WHERE UPPER(agmt.AGRMT_STATUS_CD) NOT IN ('CANCELLED','WRTOFFCAN','BNKPCYCAN','CUTOFFCAN') and mas.CUSTOMER_ID <> '0' 
            and IFNULL(smas.DIM_BASE_ADDR_KEY,'') <> '' and  IFNULL(amc.DIM_BASE_ADDR_KEY,'')<>''
    )
    QUALIFY DENSE_RANK() OVER(PARTITION BY WML_ID ORDER BY ACCOUNT_STATUS,ACCOUNT_CANCELLED DESC)=1
) a
LEFT JOIN 
            (
               select wml_id,zone_id, CASE WHEN zone_layer_name IN ('SOS_OTHER','SOS_OMR','PRICING_OMR') then 'OPEN MARKET' 
                                                                                      when zone_layer_name = 'FRANCHISE' then 'FRANCHISE'
                                                                                      else zone_layer_name end as zone_layer_name
                FROM  RESIADDRESS_ODS_PARCEL_ZONE 
            ) pz on pz.wml_id = a.wml_id 
           AND CASE WHEN DIM_PRICING_CUST_CLASS_KEY IS NOT NULL AND ZONE_LAYER_NAME IS NOT NULL 
                        THEN 
                            CASE WHEN pz.zone_layer_name IN ('SOS_OMR','PRICING_OMR','SOS_OTHER') THEN 'OPEN MARKET'
                                ELSE pz.zone_layer_name END  = a.DIM_PRICING_CUST_CLASS_KEY 
                    ELSE 1=1 END
LEFT JOIN RESICONTRACT_ODS_GEO_ZONE gz on pz.zone_id = gz.zone_id
where LAST_MAS_NO is not null 
) a
qualify dense_rank() over(partition by a.WML_ID ,a.LAST_MAS_NO ORDER BY a.counter desc)=1


