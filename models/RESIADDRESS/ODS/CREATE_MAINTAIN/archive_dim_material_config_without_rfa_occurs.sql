{{
    config(
        materialized='table'
        ,pre_hook  = "
                        update {{ source('reference_ods', 'dim_customer_route_config') }} a
                        set a.OCCURS = NULL
                        where a.zone_id in 
                                    (
                                        select distinct zone_id from {{ source('presentation_resiaddress', 'dim_customer_mas_config_vw') }}
                                        where mas_master_bill_cmpny_cd is null and mas_master_bill_cust_num is null
                                    )
                    "
        ,post_hook = "
                        update {{ source('reference_ods', 'dim_customer_route_config') }} a
                        set a.OCCURS = CASE WHEN material_category = 'YWAS' and b.OCCURS = 'EO' THEN 'EO' 
                                            WHEN material_category = 'YWAS' and b.OCCURS <> 'EO' THEN '1234'
                                            WHEN material_category <> 'YWAS' and b.OCCURS = 'EO' THEN NULL 
                                            ELSE b.OCCURS  END
                        from {{ source('resiaddress_ods', 'dim_material_config_without_rfa_occurs') }} b 
                        where a.ACTIVE_FLG = 'Y' and a.zone_id = b.zone_id 
                        and b.material_category = a.material_type
                    "
    )
}}

with presentation_resiaddress_dim_customer_mas_config_vw as (

    select * from {{ source('presentation_resiaddress', 'dim_customer_mas_config_vw') }}
    where mas_master_bill_cmpny_cd is null and mas_master_bill_cust_num is null

),

resiaddress_ods_fct_customer_identification as (

    select * from {{ source('resiaddress_ods', 'fct_customer_identification') }} 
        where zone_id in (select distinct zone_id from presentation_resiaddress_dim_customer_mas_config_vw)
            and route_date >= current_date() - 180
),

resiaddress_ods_parcel_zone as (

    select * from {{ source('resiaddress_ods', 'parcel_zone') }}
),

resiaddress_ods_customer as 
(
    select a.*,b.zone_id from {{ source('resiaddress_ods', 'customer') }} a 
    join resiaddress_ods_parcel_zone b 
    on a.wml_id = b.wml_id
    where route_execution_date > dateadd(month, -6, current_date())
          and service_lat is not null
          and ndx is null
          and zone_id in  (
                            select distinct zone_id from presentation_resiaddress_dim_customer_mas_config_vw
                          )
),

datamart_generic_dim_haul_site_route as 
(
    select * from {{ source('datamart_generic', 'dim_haul_site_route') }}
),

reference_ods_st_sublob_material_config as 
(
    select * from {{ source('reference_ods', 'st_sublob_material_config') }}
),

CTE_MSW AS 
(
select  wml_id
        , zone_id
        , dayname(to_date(route_date)) as dayname
        , CASE WHEN MOD(week(to_date(route_date)),2)=0 THEN 'E' ELSE 'O' END as occurs 
        , ceil(day(to_date(route_date)) / 7, 0) as Week_Of_Month
        , Month(to_date(route_date)) as Month
        , Material_category
        , route_date
        , 1 as  counts
from resiaddress_ods_fct_customer_identification 
where route_date >= current_date()-60 and material_category = 'MSW'
group by 1,2,3,4,5,6,7,8
union 
select  wml_id
        , zone_id
        , dayname(to_date(route_execution_date)) as dayname
        , CASE WHEN MOD(week(to_date(route_execution_date)),2)=0 THEN 'E' ELSE 'O' END as occurs 
        , ceil(day(to_date(route_execution_date)) / 7, 0) as Week_Of_Month
        , Month(to_date(route_execution_date)) as Month
        , ifnull(lob.material_category, 'Unknown') as Material_category
        , route_execution_date as route_date
        , 1 as  counts
from resiaddress_ods_customer cu 
left join datamart_generic_dim_haul_site_route hsr on cu.route_num = hsr.route_num and cu.hauling_site = hsr.dim_org_site_key
left join reference_ods_st_sublob_material_config lob on hsr.dim_collect_sub_lob_key = lob.sub_lob_cd  
where route_date >= current_date() - 60 and lob.material_category = 'MSW'
group by 1,2,3,4,5,6,7,8
),

CTE_SSRY AS 
(
select  wml_id
        , zone_id
        , dayname(to_date(route_date)) as dayname
        , CASE WHEN MOD(week(to_date(route_date)),2)=0 THEN 'E' ELSE 'O' END as occurs 
        , ceil(day(to_date(route_date)) / 7, 0) as Week_Of_Month
        , Month(to_date(route_date)) as Month
        , UPPER(ifnull(material_category, 'Unknown')) as Material_category
        , route_date
        , 1 as  counts
from resiaddress_ods_fct_customer_identification 
where route_date >= current_date()-90 and material_category = 'RECYCLABLE'
group by 1,2,3,4,5,6,7,8
union 
select  wml_id
        , zone_id
        , dayname(to_date(route_execution_date)) as dayname
        , CASE WHEN MOD(week(to_date(route_execution_date)),2)=0 THEN 'E' ELSE 'O' END as occurs 
        , ceil(day(to_date(route_execution_date)) / 7, 0) as Week_Of_Month
        , Month(to_date(route_execution_date)) as Month
        , UPPER(ifnull(lob.material_category, 'Unknown')) as Material_category
        , route_execution_date as route_date
        , 1 as  counts
from resiaddress_ods_customer cu 
left join datamart_generic_dim_haul_site_route hsr on cu.route_num = hsr.route_num and cu.hauling_site = hsr.dim_org_site_key
left join reference_ods_st_sublob_material_config lob on hsr.dim_collect_sub_lob_key = lob.sub_lob_cd  
where route_date >= current_date() - 90 and lob.material_category = 'RECYCLABLE'
group by 1,2,3,4,5,6,7,8
),

CTE_YWAS AS 
(
select  wml_id
        , zone_id
        , dayname(to_date(route_date)) as dayname
        , CASE WHEN MOD(week(to_date(route_date)),2)=0 THEN 'E' ELSE 'O' END as occurs 
        , ceil(day(to_date(route_date)) / 7, 0) as Week_Of_Month
        , Month(to_date(route_date)) as Month
        , CASE WHEN UPPER(Material_category) IN ('ORGANIC','YARD WASTE ORGANIC','ORGANIC YARD WASTE') THEN 'YARD WASTE ORGANIC' 
          ELSE UPPER(Material_category) END Material_category
        , route_date
        , 1 as  counts
from resiaddress_ods_fct_customer_identification 
where material_category IN ('ORGANIC','YARD WASTE ORGANIC','ORGANIC YARD WASTE')
group by 1,2,3,4,5,6,7,8
union 
select  wml_id
        , zone_id
        , dayname(to_date(route_execution_date)) as dayname
        , CASE WHEN MOD(week(to_date(route_execution_date)),2)=0 THEN 'E' ELSE 'O' END as occurs 
        , ceil(day(to_date(route_execution_date)) / 7, 0) as Week_Of_Month
        , Month(to_date(route_execution_date)) as Month
        , CASE WHEN UPPER(ifnull(lob.material_category, 'Unknown')) IN ('ORGANIC','YARD WASTE ORGANIC','ORGANIC YARD WASTE') THEN 'YARD WASTE ORGANIC' 
          ELSE UPPER(ifnull(lob.material_category, 'Unknown')) END as Material_category
        , route_execution_date as route_date
        , 1 as  counts
from resiaddress_ods_customer cu 
left join datamart_generic_dim_haul_site_route hsr on cu.route_num = hsr.route_num and cu.hauling_site = hsr.dim_org_site_key
left join reference_ods_st_sublob_material_config lob on hsr.dim_collect_sub_lob_key = lob.sub_lob_cd  
where lob.material_category IN ('ORGANIC','YARD WASTE ORGANIC','ORGANIC YARD WASTE')
group by 1,2,3,4,5,6,7,8
),

CTE AS 
(
    SELECT wml_id
        , zone_id
        , dayname
        , occurs 
        , Week_Of_Month
        , Month
        , Material_category
        , route_date
        , counts 
    FROM CTE_MSW
    UNION 
    SELECT wml_id
        , zone_id
        , dayname
        , occurs 
        , Week_Of_Month
        , Month
        , Material_category
        , route_date
        , counts
    FROM CTE_SSRY
/*
    UNION 
    SELECT wml_id
        , zone_id
        , dayname
        , occurs 
        , Week_Of_Month
        , Month
        , Material_category
        , route_date
        , counts
    FROM CTE_YWAS
*/
),

CTE2 AS 
(
select zone_id
      ,wml_id
      ,case when occurs in ('E','O') and WEEKS = '1' and  total >1 Then '1'
            when occurs in ('E','O') and WEEKS = '2' and  total >1 Then '2'
            when occurs in ('E','O') and WEEKS = '3' and  total >1 Then '3'
            when occurs in ('E','O') and WEEKS = '4' and  total >1 Then '4'
       else occurs end as occurs
      ,material_category
      ,weeks
      ,sum(records) as total_serviced
from 
( 
select wml_id
      ,zone_id
      ,material_category
      ,listagg(distinct occurs, ',' ) WITHIN GROUP (ORDER BY occurs) as Occurs
      ,listagg(distinct month, ',') WITHIN GROUP (ORDER BY month) as Months
      ,listagg(distinct dayname,',') WITHIN GROUP (ORDER BY dayname) as days
      ,listagg(distinct WEEK_OF_MONTH,',') WITHIN GROUP (ORDER BY WEEK_OF_MONTH) as weeks
      ,sum(counts) as total
      ,1 as records
from CTE
--where zone_id = 'GIS572220' and material_category = 'RECYCLABLE'
group by 1,2,3
order by wml_id
) group by 1,2,3,4,5
order by zone_id
),

CTE3 as
(
SELECT a.ZONE_ID,OCCURS,a.MATERIAL_CATEGORY,
counts, count(*) as record_count FROM CTE2 a
JOIN (SELECT ZONE_ID, MATERIAL_CATEGORY, COUNT(*) counts FROM CTE2 GROUP BY 1,2) b
ON a.ZONE_ID = b.ZONE_ID and a.MATERIAL_CATEGORY = b.MATERIAL_CATEGORY
group by 1,2,3,4
--QUALIFY ROW_NUMBER() OVER(PARTITION BY a.ZONE_ID,a.MATERIAL_CATEGORY ORDER BY COUNTS desc)= 1
order by 1
), 

CTE4 as 
(
select * from CTE3
  PIVOT(SUM(RECORD_COUNT) FOR OCCURS IN ('E', 'O','E,O','1','2','3','4') DEFAULT ON NULL (0)
 ) AS p (ZONE_ID,MATERIAL_CATEGORY,COUNTS, E, O, EO,X1,X2,X3,X4)
  ORDER BY ZONE_ID,MATERIAL_CATEGORY,COUNTS
),

CTE_x as 
(
    select  wml_id
            ,zone_id
            ,material_category
            ,listagg(distinct occurs,',') as occur_value
    from CTE_YWAS group by 1,2,3
), 

CTE_YAWSX AS
(
select  zone_id,  
        material_category,
        sum(case when occur_value in ('E,O','O,E') then 1 else 0 end) as EO,
        sum(case when occur_value in ('E','O') then 1 else 0 end) as E_O
from CTE_x 
group by 1,2
)
SELECT a.ZONE_ID ,
	CASE WHEN a.MATERIAL_CATEGORY = 'MSW' then 'MSW'
         WHEN a.MATERIAL_CATEGORY = 'YARD WASTE ORGANIC' then 'YWAS'
         WHEN a.MATERIAL_CATEGORY = 'RECYCLABLE' then 'SSRY'
    ELSE a.MATERIAL_CATEGORY END AS MATERIAL_CATEGORY,
	a.COUNTS ,
	a.E ,
	a.O ,
	a.EO ,
	a.X1 ,
	a.X2 ,
	a.X3 ,
	a.X4 ,
    NULL AS E_O,
    case when ((E/COUNTS)*100 > 15 and (O/COUNTS)*100 > 50) 
                     OR ((E/COUNTS)*100 > 50 and (O/COUNTS)*100 > 15)
                     OR ((E/COUNTS)*100 > 15 and (O/COUNTS)*100 > 15 and (EO/COUNTS)*100 >30)
                     OR ((EO/COUNTS)*100 > 50)
                     OR ((O/COUNTS)*100 > 40 and (E/COUNTS)*100 > 40)     
                then 'EO'    
               when  ((O/COUNTS)*100 > 50 and (E/COUNTS)*100 < 15 and E <> 0) then 'O'
               when  ((E/COUNTS)*100 > 50 and (O/COUNTS)*100 < 15 and O <> 0) then 'E'   
               when  (X1/COUNTS)*100 > 30 then '1'
               when  (X2/COUNTS)*100 > 30 then '2'
               when  (X3/COUNTS)*100 > 30 then '3'
               when  (X4/COUNTS)*100 > 30 then '4'        
               when E > O then 'E' 
          else 'O' end as OCCURS FROM CTE4 a 
join presentation_resiaddress_dim_customer_mas_config_vw b 
on a.zone_id = b.zone_id 
UNION ALL 
SELECT a.ZONE_ID ,
	CASE WHEN a.MATERIAL_CATEGORY = 'MSW' then 'MSW'
         WHEN a.MATERIAL_CATEGORY = 'YARD WASTE ORGANIC' then 'YWAS'
         WHEN a.MATERIAL_CATEGORY = 'RECYCLABLE' then 'SSRY'
    ELSE a.MATERIAL_CATEGORY END AS MATERIAL_CATEGORY,
	ifnull(EO,0) + ifnull(E_O,0) as COUNTS ,
	NULL as E ,
	NULL as O ,
	a.EO ,
	NULL as X1 ,
	NULL as X2 ,
	NULL as X3 ,
	NULL as X4 ,
    a.E_O,
    CASE WHEN a.EO > a.E_O then 'EO' else '1234' END as OCCURS 
FROM CTE_YAWSX a 
join presentation_resiaddress_dim_customer_mas_config_vw b 
on a.zone_id = b.zone_id



