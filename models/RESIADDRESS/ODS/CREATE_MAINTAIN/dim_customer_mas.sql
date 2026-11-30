{{
    config(
        materialized='table'
    )
}}

with resiaddress_ods_fct_pda_summary_agg_v2 as 
(
    select * from {{ source('resiaddress_ods', 'fct_pda_summary_agg_v2') }}
),

resiaddress_ods_address_master_cleansed as 
(
    select * from {{ source('resiaddress_ods', 'address_master_cleansed') }}
),

presentation_resiaddress_dim_customer_mas_config_vw as 
(
    select * from {{ source('presentation_resiaddress', 'dim_customer_mas_config_vw') }}
),

salesforce_ods_target_county_code__c_vw as 
(
    select * from {{ source('salesforce_ods', 'target_county_code__c_vw') }}
),

presentation_common_dim_cust_agrmt_vw as 
(
    select * from {{ source('presentation_common', 'dim_cust_agrmt_vw') }}
),

resiaddress_ods_land_use_lut as 
(
    select * from {{ source('resiaddress_ods', 'land_use_lut') }}
),

axciom_ods_inbound_indirect_bill_curr_qtr_vw as 
(
    select * from {{ source('acxiom_ods', 'inbound_indirect_bill_curr_qtr_vw') }}
),

acxiom_ods_acxiom_inbound_indirect_bill_email as 
(
    select * from {{ source('acxiom_ods', 'acxiom_inbound_indirect_bill_email') }}
),

reference_ods_dim_customer_land_use_code_config as 
(
    select * from {{ source('reference_ods', 'dim_customer_land_use_code_config') }}
)

select distinct 
        a.zone_id,
        cav.MAS_COMPANY_CD,
        cav.MAS_LIBRARY_NAME as MAS_LIBRARY_CD,
                UPPER(CASE 
              WHEN ax.LAST_NAME is null 
                THEN 
                    CASE 
                        WHEN (a.OWNER ='' or a.OWNER like '%CONFIDENTIAL%') THEN 'CURRENT RESIDENT' 
                    ELSE 
                        CASE 
                            WHEN a.LASTNAME = '' THEN OWNER ELSE trim(a.FIRSTNAME || ' ' || a.LASTNAME) 
                        END 
                    END 
                ELSE trim(ax.first_name || ' ' || ax.last_name ) 
              END)  as BILL_CONTACT,
        UPPER(CASE 
              WHEN ax.LAST_NAME is null 
                THEN 
                    CASE 
                        WHEN (a.OWNER ='' or a.OWNER like '%CONFIDENTIAL%') THEN 'CURRENT RESIDENT' 
                    ELSE 
                        CASE 
                            WHEN a.LASTNAME = '' THEN OWNER ELSE trim(a.LASTNAME || ', ' || a.FIRSTNAME) 
                        END 
                    END 
                ELSE trim(ax.last_name || ', ' || ax.first_name || ifnull(' ' || ax.middle_name, '')) 
              END) as BILL_TO_NAME,
        a.address_number as BILL_TO_ADDRESS_NO,
        upper(trim(ifnull(a.street_name_pre_directional || ' ', '') || a.street_name || ' ' || ifnull(a.street_name_post_type || ' ', '') || ifnull(a.occupancy_type || ' ', '') 
                     || ifnull(a.occupancy_identifier || ' ', ''))) as BILL_TO_ADDRESS_STREET,
        upper(a.city) as BILL_TO_ADDRESS_CITY_NM,
        a.state_name as BILL_TO_ADDRESS_STATE_CD,
        a.zip_code as BILL_TO_ADDRESS_ZIP_CD,
        cmc.SERVICE_ADDRESS_COUNTRY_CD as bill_to_address_cntry_cd,
        trim(ax.phone_area_code || ax.phone_number) as BILL_TO_PHONE_NO,
        upper(em.email) as BILL_TO_EMAIL,
        cmc.BILL_TO_EMAIL_STATUS_CD,
        a.address_number as SERVICE_ADDRESS_NO, 
        upper(a.street_name) as street_name, 
        upper(a.street_name_post_type) as street_name_post_type, 
        upper(trim(ifnull(a.street_name_pre_directional || ' ', '') || a.street_name || ' ' || ifnull(a.street_name_post_type || ' ', '') || ifnull(a.occupancy_type || ' ', '') 
                     || ifnull(a.occupancy_identifier || ' ', ''))) as SERVICE_ADDRESS_STREET, 
        upper(a.city) as SERVICE_ADDRESS_CITY_NM, 
        a.state_name as SERVICE_ADDRESS_STATE_CD,
        a.zip_code as SERVICE_ADDRESS_ZIP_CD,
        trim(ax.phone_area_code || ax.phone_number) as SERVICE_PHONE_NO,
        cmc.SERVICE_ADDRESS_COUNTRY_CD as SERVICE_ADDRESS_CNTRY_CD,
        upper(em.email) as SERVICE_EMAIL,
        a.wml_id as wml_id, 
        a.service_lat as lat,
        a.service_lon as lon,
        cmc.SERVICE_EMAIL_STATUS_CD,
        CASE WHEN a.summary = 'Match-Mailable' THEN 'Y' ELSE 'N' END as SERVICE_ADDRESS_VALID_CD,
        --UPPER(CASE WHEN ax.LAST_NAME is null THEN CASE WHEN a.OWNER IS NULL THEN cmc.service_contact_name_prefix || upper(a.city) ELSE trim(FIRSTNAME || ' ' || LASTNAME) END ELSE trim(ax.first_name || ' ' || ifnull(ax.middle_name || ' ', '') || ax.last_name) END) as SERVICE_CONTACT_NAME,
        UPPER(CASE 
              WHEN ax.LAST_NAME is null 
                THEN 
                    CASE 
                        WHEN (a.OWNER ='' or a.OWNER like '%CONFIDENTIAL%') THEN 'CURRENT RESIDENT' 
                    ELSE 
                        CASE 
                            WHEN a.LASTNAME = '' THEN OWNER ELSE trim(a.FIRSTNAME || ' ' || a.LASTNAME) 
                        END 
                    END 
                ELSE trim(ax.first_name || ' ' || ax.last_name ) 
              END) as SERVICE_CONTACT_NAME,

        UPPER(CASE 
              WHEN ax.LAST_NAME is null 
                THEN 
                    CASE 
                        WHEN (a.OWNER ='' or a.OWNER like '%CONFIDENTIAL%') THEN 'CURRENT RESIDENT' 
                    ELSE 
                        CASE 
                            WHEN a.LASTNAME = '' THEN OWNER ELSE trim(a.LASTNAME || ', ' || a.FIRSTNAME) 
                        END 
                    END 
                ELSE trim(ax.last_name || ', ' || ax.first_name || ifnull(' ' || ax.middle_name, '')) 
              END) as SERVICE_ADDRESS_NAME,
        cmc.MAS_STATUS_CD_1,
        cmc.MAS_STATUS_CD_2,
        cmc.MAS_STATUS_CD_3,
        cmc.MAS_STATUS_CD_4,
        cmc.MAS_STATUS_CD_5,
        cmc.MAS_STATUS_CD_6,
        cmc.MAS_STATUS_CD_7,
        cmc.MAS_STATUS_CD_8,
        cmc.MAS_STATUS_CD_9,
        cmc.MAS_STATUS_CD_10,
        '' as MAS_BILL_TO_CUST_NO,
        cmc.MAS_BILL_TO_CYCLE_CD,
        cmc.MAS_FINANCE_FEE_CD,
        cmc.MAS_PAYMENT_TERMS,
        cmc.MAS_TAX_PROFILE_CD,
        cav.dim_muni_key as MAS_MUNI_CD,
        --cav.county_cd as MAS_COUNTY_CD,
        coalesce(CC."NAME", cav.COUNTY_CD)  as MAS_COUNTY_CD, --New
        cmc.MAS_PRICE_GROUP_CD,
        coalesce(cmc.mas_start_dt, CURRENT_DATE) as MAS_START_DT,
        cmc.MAS_COMMENTS,
        cmc.MAS_SALES_ID,
        cmc.MAS_COD_ACCT_CD,
        cmc.MAS_CREDIT_APP_CD,
        cmc.MAS_SPECIAL_CARE_CD,
        cmc.MAS_PRE_LIEN_CD,
        cmc.MAS_FUEL_CHRG,
        cmc.MAS_ENVIRO_CHRG,
        cmc.MAS_RCR_CHRG,
        cmc.MAS_ADMIN_CHRG,
        CASE WHEN    (l.land_use_desc like any  (SELECT land_use_desc FROM  reference_ods_dim_customer_land_use_code_config WHERE UPPER(ACTION)='EXCLUDE')) and (a.pda_type_desc like 'Active%' and a.customer_unique_no =0) THEN 'EXCLUDED_LAND_USE_CODE'
             WHEN (a.pda_type_desc like 'Active%' and a.customer_unique_no =0) THEN 'SUSPECT'
             WHEN (l.land_use_desc like any  (SELECT land_use_desc FROM reference_ods_dim_customer_land_use_code_config WHERE UPPER(ACTION)='EXCLUDE')) and (a.pda_type_desc like 'Active%' and a.customer_unique_no >0 and ifnull(a.last_cancelled_date,'0001-01-01') < current_date()) THEN 'EXCLUDED_LAND_USE_CODE'
             WHEN (a.pda_type_desc like 'Active%' and a.customer_unique_no >0 and ifnull(a.last_cancelled_date,'0001-01-01') < current_date()) THEN 'SUSPECT'
             WHEN (a.pda_type_desc like 'Active%' and customer_unique_no >0) THEN 'ACTIVE'
             WHEN (l.land_use_desc like any  (SELECT land_use_desc FROM reference_ods_dim_customer_land_use_code_config WHERE UPPER(ACTION)='EXCLUDE')) THEN 'EXCLUDED_LAND_USE_CODE'
        ELSE 'SUSPECT' END as pda_type_desc,
        a.pda_type_desc as pda_type_desc_raw,
        a.customer_unique_no,
        a.citybill_delta_ind,
        CASE
         when (l.land_use_desc like any  (SELECT land_use_desc FROM reference_ods_dim_customer_land_use_code_config WHERE UPPER(ACTION)='EXCLUDE')) and (a.pda_type_desc like 'Active%' and a.customer_unique_no =0) THEN 'Active Customer because city billed but no customerID, Excluded because of landUseCode'
                   when (a.pda_type_desc like 'Active%' and a.customer_unique_no =0) THEN 'Active Customer because city billed but no customerID hence SUSPECT'
         WHEN (l.land_use_desc like any  (SELECT land_use_desc FROM reference_ods_dim_customer_land_use_code_config WHERE UPPER(ACTION)='EXCLUDE')) and (a.pda_type_desc like 'Active%' and a.customer_unique_no >0 and ifnull(a.last_cancelled_date,'0001-01-01') < current_date()) THEN 'Active Customer because city billed but Cancelled,Excluded because of landUseCode'
         WHEN (a.pda_type_desc like 'Active%' and a.customer_unique_no >0 and ifnull(a.last_cancelled_date,'0001-01-01') < current_date()) THEN 'Active Customer because city billed but Cancelled'
                    WHEN (a.pda_type_desc like 'Active%' and customer_unique_no >0) THEN 'ACTIVE'
         WHEN (l.land_use_desc like any  (SELECT land_use_desc FROM reference_ods_dim_customer_land_use_code_config WHERE UPPER(ACTION)='EXCLUDE')) THEN 'Actual Suspects,Excluded because of landUseCode'
               ELSE 'SUSPECT' END as pda_type_desc_reason, ----EA 55001
        a.land_use_code,--EA 55001
        a.last_cancelled_date,--EA 55001
        case when cav.mas_company_cd is not null then 'Y' ELSE 'N' END as  RFA_FLG 
  from (
        select a.zone_id
             , a.wml_id
             , a.address_number
             , a.street_name
             , a.street_name_post_type
             , a.street_name_pre_directional
             , a.occupancy_type
             , a.occupancy_identifier
             , a.city
             , a.owner
             , a.FIRSTNAME
             , a.LASTNAME
             , a.land_use_code
             , a.service_lat
             , a.service_lon
             , a.state_name
             , a.summary
             , a.pda_type_desc
             , a.source
             , a.last_mas_no::string as customer_unique_no
             , a.ACCOUNT_CANCEL_DATE as last_cancelled_date
             , a.dim_address_key
             , a.citybill_delta_ind
             , a.zip_code
             , row_number() over (partition by a.zone_id, a.dim_address_key, a.last_mas_no order by wml_id desc) as id 
        from resiaddress_ods_fct_pda_summary_agg_v2 a --prd to dev
            where street_name <> '' and address_number <> ''
        group by a.zone_id, a.wml_id, a.address_number, 
            a.street_name, 
            a.street_name_post_type, 
            a.street_name_pre_directional,
            a.street_name_post_type,
            a.occupancy_type,
            a.occupancy_identifier, 
            a.city, 
            a.land_use_code,
            a.service_lat,
            a.service_lon,
            a.pda_type_desc,
            a.source,
            a.summary,
            a.owner,
            a.firstname,
            a.lastname,
            a.state_name,
            a.ACCOUNT_CANCEL_DATE,
            a.zip_code,
            a.last_mas_no, 
            dim_address_key, 
            a.citybill_delta_ind
        ) as a
    left join resiaddress_ods_address_master_cleansed CN on a.wml_id = cn.source_id   --New
    join presentation_resiaddress_dim_customer_mas_config_vw cmc on a.zone_id = cmc.zone_id
    left join salesforce_ods_target_county_code__c_vw CC on upper(CN."COUNTY_NAME") = upper(CC."COUNTY_DESCRIPTION__C") and ('ARDTA.'||cc.mas_library__c) = cmc.MAS_LIBRARY_NAME and cc.state__c = a.state_name   --New and 
    left join presentation_common_dim_cust_agrmt_vw cav on cav.mas_company_cd::string = cmc.mas_master_bill_cmpny_cd::string and cav.mas_cust_num = cmc.mas_master_bill_cust_num and cav.mas_library_name = cmc.mas_library_name
    left join resiaddress_ods_land_use_lut l on a.land_use_code::string = l.land_use_cd::string and l.source = a.source
    left join axciom_ods_inbound_indirect_bill_curr_qtr_vw ax on a.wml_id = ax.wml_id
    left join acxiom_ods_acxiom_inbound_indirect_bill_email em on a.wml_id = em.wml_id and em.quarter = 'Q4' and em.year = '2024'
    where 1=1 
        and not (coalesce(land_use_desc, '0') like any ('%VACANT%', '%RESIDENTIAL LOT%', '%RESIDENTIAL ACREAGE%'))
        and a.wml_id is not null
        and cmc.status_cd = 'A'
        and ((coalesce(cmc.CITY_BILL_ONLY_FLAG, 'N')='N') or (CITY_BILL_ONLY_FLAG = 'Y' and cn.CITYBILL_DELTA_IND))
        and a.id = 1
		and ((coalesce(cmc.exclude_suspect_not_serviced,'N')='N' )  --added for EA-51678 (WHEN 'N' return everything) -and (lower(pda_type_desc_raw)!='suspect' and lower(pda_type_desc_raw)!='suspect not serviced')
		OR (cmc.exclude_suspect_not_serviced='Y' and (pda_type_desc_raw like 'Active%' or  lower(pda_type_desc_raw)='suspect'))) --added for EA-51678 (When 'Y' Active + Suspect)		
    QUALIFY row_number() OVER (PARTITION BY a.ZONE_ID, SERVICE_ADDRESS_NO, SERVICE_ADDRESS_STREET, SERVICE_ADDRESS_CITY_NM, SERVICE_ADDRESS_STATE_CD, CUSTOMER_UNIQUE_NO ORDER BY a.wml_id) = 1