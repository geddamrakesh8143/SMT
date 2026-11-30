{{
    config(
        materialized='table'
    )
}}

with RESICONTRACT_ODS_MAS_SMARTY_ADDRESS_VW as (

    select * from {{ source('resicontract_ods', 'mas_smarty_address_vw') }}
  
),

presentation_common_dim_cust_agrmt_vw as (

    select * from {{ ref('COMMON_DIM_CUST_AGRMT_VW') }}
  
),

resiaddress_ods_address_master_cleansed as (

    select * from  {{ source('resiaddress_ods', 'address_master_cleansed') }}
    qualify ROW_NUMBER() over(partition by source_id order by source_id)=1
)

select distinct source_id,customer_unique_no,max(Total_units) as Total_units, 
min(CASE WHEN Total_units > 1 THEN 'MULTI' ELSE 'SINGLE' END) AS RESIDENCY_IDENTIFIER from 
(
select IFNULL(smas.ADDRESS_NUMBER,'') AS ADDRESS_NUMBER 
     , IFNULL(smas.STREET_NAME_PRE_DIRECTIONAL,'') AS STREET_NAME_PRE_DIRECTIONAL
     , IFNULL(smas.STREET_NAME,'') AS STREET_NAME
     , IFNULL(smas.STREET_NAME_POST_TYPE,'') AS STREET_NAME_POST_TYPE
     , IFNULL(smas.PLACE_NAME,'') AS PLACE_NAME
     , IFNULL(smas.STATE_NAME,'') AS STATE_NAME
     , source_id
     , customer_unique_no  
from RESICONTRACT_ODS_MAS_SMARTY_ADDRESS_VW smas
JOIN resiaddress_ods_address_master_cleansed amc
ON EQUAL_NULL(amc.address_number, smas.address_number)
            AND EQUAL_NULL(amc.street_name_pre_directional, smas.street_name_pre_directional)
            AND EQUAL_NULL(amc.street_name, smas.street_name)
            AND EQUAL_NULL(amc.street_name_post_type, smas.street_name_post_type)
            AND EQUAL_NULL(amc.place_name, smas.place_name)
            AND EQUAL_NULL(amc.state_name, smas.state_name)
            /*Ram changes to avoid duplicates*/
         --   AND CASE WHEN amc.OCCUPANCY_TYPE is not null and amc.OCCUPANCY_TYPE is not null then( EQUAL_NULL(smas.OCCUPANCY_TYPE, amc.OCCUPANCY_TYPE)) ELSE 1=1 END
         --   AND CASE WHEN amc.OCCUPANCY_IDENTIFIER is not null and amc.OCCUPANCY_IDENTIFIER is not null then( EQUAL_NULL(smas.OCCUPANCY_IDENTIFIER, amc.OCCUPANCY_IDENTIFIER)) ELSE 1=1 END
UNION
select IFNULL(smas.ADDRESS_NUMBER,'') AS ADDRESS_NUMBER 
     , IFNULL(smas.STREET_NAME_PRE_DIRECTIONAL,'') AS STREET_NAME_PRE_DIRECTIONAL
     , IFNULL(smas.STREET_NAME,'') AS STREET_NAME
     , IFNULL(smas.STREET_NAME_POST_TYPE,'') AS STREET_NAME_POST_TYPE
     , IFNULL(smas.PLACE_NAME,'') AS PLACE_NAME
     , IFNULL(smas.STATE_NAME,'') AS STATE_NAME
     , source_id
     , customer_unique_no  
from RESICONTRACT_ODS_MAS_SMARTY_ADDRESS_VW smas
JOIN resiaddress_ods_address_master_cleansed amc
ON smas.dim_address_key = amc.dim_address_key
UNION 
select IFNULL(smas.ADDRESS_NUMBER,'') AS ADDRESS_NUMBER 
     , IFNULL(smas.STREET_NAME_PRE_DIRECTIONAL,'') AS STREET_NAME_PRE_DIRECTIONAL
     , IFNULL(smas.STREET_NAME,'') AS STREET_NAME
     , IFNULL(smas.STREET_NAME_POST_TYPE,'') AS STREET_NAME_POST_TYPE
     , IFNULL(smas.PLACE_NAME,'') AS PLACE_NAME
     , IFNULL(smas.STATE_NAME,'') AS STATE_NAME
     , source_id
     , customer_unique_no  
from RESICONTRACT_ODS_MAS_SMARTY_ADDRESS_VW smas
JOIN resiaddress_ods_address_master_cleansed amc
ON smas.dim_base_addr_key = amc.dim_base_addr_key
) a 
JOIN 
(
     select IFNULL(smas.ADDRESS_NUMBER,'') AS ADDRESS_NUMBER 
     , IFNULL(smas.STREET_NAME_PRE_DIRECTIONAL,'') AS STREET_NAME_PRE_DIRECTIONAL
     , IFNULL(smas.STREET_NAME,'') AS STREET_NAME
     , IFNULL(smas.STREET_NAME_POST_TYPE,'') AS STREET_NAME_POST_TYPE
     , IFNULL(smas.PLACE_NAME,'') AS PLACE_NAME
     , IFNULL(smas.STATE_NAME,'') AS STATE_NAME
     , COUNT(DISTINCT smas.OCCUPANCY_IDENTIFIER) Total_units
from RESICONTRACT_ODS_MAS_SMARTY_ADDRESS_VW smas
JOIN resiaddress_ods_address_master_cleansed amc
ON EQUAL_NULL(amc.address_number, smas.address_number)
            AND EQUAL_NULL(amc.street_name_pre_directional, smas.street_name_pre_directional)
            AND EQUAL_NULL(amc.street_name, smas.street_name)
            AND EQUAL_NULL(amc.street_name_post_type, smas.street_name_post_type)
            AND EQUAL_NULL(amc.place_name, smas.place_name)
            AND EQUAL_NULL(amc.state_name, smas.state_name)
JOIN presentation_common_dim_cust_agrmt_vw c 
ON TRY_TO_NUMBER(c.CUST_AGRMT_UNIQUE_NUM) = TRY_TO_NUMBER(smas.customer_unique_no)
WHERE ltrim(rtrim(c.AGRMT_STATUS_CD)) NOT IN ('CANCELLED','WRTOFFCAN','BNKPCYCAN','CUTOFFCAN')
--WHERE IFNULL(smas.OCCUPANCY_IDENTIFIER,'') <> ''
         --   AND CASE WHEN amc.OCCUPANCY_TYPE is not null and amc.OCCUPANCY_TYPE is not null then( EQUAL_NULL(smas.OCCUPANCY_TYPE, amc.OCCUPANCY_TYPE)) ELSE 1=1 END
         --   AND CASE WHEN amc.OCCUPANCY_IDENTIFIER is not null and amc.OCCUPANCY_IDENTIFIER is not null then( EQUAL_NULL(smas.OCCUPANCY_IDENTIFIER, amc.OCCUPANCY_IDENTIFIER)) ELSE 1=1 END
--where amc.ADDRESS_NUMBER like '%240%' AND amc.street_name like '%End%' and amc.place_name like '%Punta Gorda%'
GROUP BY 1,2,3,4,5,6
--having COUNT(DISTINCT smas.OCCUPANCY_IDENTIFIER)>1;
UNION 
    select IFNULL(smas.ADDRESS_NUMBER,'') AS ADDRESS_NUMBER 
     , IFNULL(smas.STREET_NAME_PRE_DIRECTIONAL,'') AS STREET_NAME_PRE_DIRECTIONAL
     , IFNULL(smas.STREET_NAME,'') AS STREET_NAME
     , IFNULL(smas.STREET_NAME_POST_TYPE,'') AS STREET_NAME_POST_TYPE
     , IFNULL(smas.PLACE_NAME,'') AS PLACE_NAME
     , IFNULL(smas.STATE_NAME,'') AS STATE_NAME
     , COUNT(DISTINCT smas.OCCUPANCY_IDENTIFIER) Total_units
from RESICONTRACT_ODS_MAS_SMARTY_ADDRESS_VW smas
JOIN resiaddress_ods_address_master_cleansed amc
ON smas.dim_address_key = amc.dim_address_key
JOIN presentation_common_dim_cust_agrmt_vw c 
ON TRY_TO_NUMBER(c.CUST_AGRMT_UNIQUE_NUM) = TRY_TO_NUMBER(smas.customer_unique_no)
WHERE ltrim(rtrim(c.AGRMT_STATUS_CD)) NOT IN ('CANCELLED','WRTOFFCAN','BNKPCYCAN','CUTOFFCAN')
GROUP BY 1,2,3,4,5,6
UNION 
    select IFNULL(smas.ADDRESS_NUMBER,'') AS ADDRESS_NUMBER 
     , IFNULL(smas.STREET_NAME_PRE_DIRECTIONAL,'') AS STREET_NAME_PRE_DIRECTIONAL
     , IFNULL(smas.STREET_NAME,'') AS STREET_NAME
     , IFNULL(smas.STREET_NAME_POST_TYPE,'') AS STREET_NAME_POST_TYPE
     , IFNULL(smas.PLACE_NAME,'') AS PLACE_NAME
     , IFNULL(smas.STATE_NAME,'') AS STATE_NAME
     , COUNT(DISTINCT smas.OCCUPANCY_IDENTIFIER) Total_units
from RESICONTRACT_ODS_MAS_SMARTY_ADDRESS_VW smas
JOIN resiaddress_ods_address_master_cleansed amc
ON smas.dim_base_addr_key = amc.dim_base_addr_key
JOIN presentation_common_dim_cust_agrmt_vw c 
ON TRY_TO_NUMBER(c.CUST_AGRMT_UNIQUE_NUM) = TRY_TO_NUMBER(smas.customer_unique_no)
WHERE ltrim(rtrim(c.AGRMT_STATUS_CD)) NOT IN ('CANCELLED','WRTOFFCAN','BNKPCYCAN','CUTOFFCAN')
GROUP BY 1,2,3,4,5,6

) b 
on EQUAL_NULL(a.address_number, b.address_number)
            AND EQUAL_NULL(a.street_name_pre_directional, b.street_name_pre_directional)
            AND EQUAL_NULL(a.street_name, b.street_name)
            AND EQUAL_NULL(a.street_name_post_type, b.street_name_post_type)
            AND EQUAL_NULL(a.place_name, b.place_name)
            AND EQUAL_NULL(a.state_name, b.state_name)
JOIN presentation_common_dim_cust_agrmt_vw c 
ON TRY_TO_NUMBER(c.CUST_AGRMT_UNIQUE_NUM) = TRY_TO_NUMBER(a.customer_unique_no)
WHERE ltrim(rtrim(c.AGRMT_STATUS_CD)) NOT IN ('CANCELLED','WRTOFFCAN','BNKPCYCAN','CUTOFFCAN')
group by 1,2