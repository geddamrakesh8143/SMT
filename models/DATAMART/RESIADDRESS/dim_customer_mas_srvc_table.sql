{{
    config(
        materialized='table'     
    )
}}

WITH service_query
AS (
    SELECT a.zone_id
        ,a.wml_id
        ,a.lat
        ,a.lon
        ,a.hauling_site
        ,a.route_num
        ,a.dy
        ,a.waste_type_descr
        ,a.pda_type_desc
        ,cnt
        ,row_number() OVER (
            PARTITION BY a.zone_id
            ,a.wml_id
            ,a.waste_type_descr ORDER BY cnt DESC
            ) AS id
    FROM (
        SELECT a.zone_id
            ,a.wml_id AS wml_id
            ,a.lat
            ,a.lon
            ,cu.hauling_site
            ,cu.route_num
            ,dayname(cu.ROUTE_EXECUTION_DATE) AS dy
            ,a.pda_type_desc
            ,CASE WHEN lob.material_category IS NULL THEN 'Unknown' ELSE lob.material_category END AS waste_type_descr
            ,count(*) AS cnt
        FROM {{ source('presentation_resiaddress', 'dim_customer_mas_vw') }} a
        LEFT JOIN {{ source('resiaddress_ods', 'customer') }} cu ON a.wml_id = cu.wml_id
            AND cu.route_execution_date > dateadd(month, - 2, CURRENT_DATE ())
        LEFT JOIN {{ source('datamart_generic', 'dim_haul_site_route') }} hsr ON cu.route_num = hsr.route_num
            AND cu.hauling_site = hsr.dim_org_site_key
        LEFT JOIN {{ source('reference_ods', 'st_sublob_material_config') }} lob ON hsr.dim_collect_sub_lob_key = lob.sub_lob_cd
        LEFT JOIN {{ source('corelogic_ods', 'corelogic') }} cl ON cl.wml_id = a.wml_id
        GROUP BY a.zone_id
            ,a.wml_id
            ,a.lat
            ,a.lon
            ,cu.hauling_site
            ,cu.route_num
            ,dy
            ,waste_type_descr
            ,a.pda_type_desc
        
        UNION
        
        SELECT cmv.zone_id
            ,sts.wml_id AS wml_id
            ,cmv.lat
            ,cmv.lon
            ,e.customer_site AS hauling_site
            ,e.ocs_route_id AS route_num
            ,dayname(e.event_date) AS dy
            ,cmv.pda_type_desc
            ,CASE WHEN sts.ocs_route_material IS NULL THEN 'Unknown' ELSE rc.material_type END AS waste_type_descr
            ,count(*) AS cnt
        FROM {{ source('presentation_resiaddress', 'dim_customer_mas_vw') }} cmv
        LEFT JOIN {{ source('resicontract_ods','pda_summary_agg_smart_truck_smarty_streets') }} sts ON cmv.wml_id = sts.wml_id
        LEFT JOIN {{ source('3rdeye_ods', 'events') }} e ON sts.eventid = e.eventid
            AND e.event_date > dateadd(month, - 2, CURRENT_DATE ())
        LEFT JOIN {{ source('reference_ods', 'dim_customer_route_config') }} rc ON e.ocs_route_id = rc.route_num
        GROUP BY cmv.zone_id
            ,sts.wml_id
            ,cmv.lat
            ,cmv.lon
            ,e.customer_site
            ,e.ocs_route_id
            ,dy
            ,waste_type_descr
            ,cmv.pda_type_desc
        ) AS a
    GROUP BY a.zone_id
        ,a.wml_id
        ,a.lat
        ,a.lon
        ,a.hauling_site
        ,a.route_num
        ,a.dy
        ,a.waste_type_descr
        ,a.pda_type_desc
        ,cnt
    )
    ,rankedCounts
AS (
    SELECT service_query.zone_id
        ,service_query.wml_id
        ,service_query.lat
        ,service_query.lon
        ,service_query.hauling_site
        ,service_query.route_num
        ,service_query.dy
        ,service_query.waste_type_descr
        ,service_query.pda_type_desc
        ,rank() OVER (
            PARTITION BY zone_id
            ,wml_id
            ,waste_type_descr
            ,hauling_site
            ,id ORDER BY id
            ) AS cntRank
        ,id
    FROM service_query
    )
    ,agg_service_route
AS (
    SELECT DISTINCT rankedCounts.ZONE_ID
        ,rankedCounts.wml_id
        ,rankedCounts.lat
        ,rankedCounts.lon
        ,'1' AS SERVICEQTY
        ,CASE WHEN rankedCounts.waste_type_descr = 'RECYCLABLE' THEN '96Y' WHEN rankedCounts.waste_type_descr = 'MSW' THEN '96S' ELSE 'RBY' END AS MASSERVICECODE
        ,CASE rankedCounts.waste_type_descr WHEN 'RECYCLABLE' THEN 'RECY' WHEN 'MSW' THEN 'MSW' ELSE 'BULK' END AS WASTELEVELCATEGORY
        ,rankedCounts.route_num AS ROUTE_NUM
        ,rankedCounts.dy AS serviceday
        ,rankedCounts.pda_type_desc
        ,rankedCounts.cntRank
        ,CASE WHEN (
                    rankedCounts.route_num IS NULL
                    OR ro.route_group_num IS NULL
                    )
                AND max_route = 1 THEN 1 WHEN (
                    (
                        rankedCounts.route_num IS NULL
                        OR ro.route_group_num IS NULL
                        )
                    AND dayo.route_group_num IS NOT NULL
                    ) THEN dayo.route_group_num WHEN (
                    rankedCounts.route_num IS NULL
                    OR ro.route_group_num IS NULL
                    ) THEN 99 ELSE ro.route_group_num END AS route_group_num
    FROM rankedCounts
    LEFT JOIN {{ source('reference_ods', 'dim_customer_route_config') }} ro ON rankedCounts.route_num = ro.route_num
        AND rankedCounts.zone_id = ro.zone_id
    LEFT JOIN {{ source('reference_ods', 'dim_customer_route_config') }} dayo ON rankedCounts.dy = dayo.service_day
        AND rankedCounts.zone_id = dayo.zone_id
    JOIN (
        SELECT zone_id
            ,max(route_group_num) AS max_route
        FROM {{ source('reference_ods', 'dim_customer_route_config') }}
        GROUP BY zone_id
        ) mg ON mg.zone_id = rankedCounts.zone_id
    WHERE cntRank = 1
        AND rankedCounts.id = 1
        AND (waste_type_descr IN ('MSW', 'RECYCLABLE', 'UNKNOWN MaterialCategory', 'Unknown'))
    )
    ,nearest_neighbor
AS (
    SELECT s.zone_id
        ,s.wml_id
        ,count_if(cn.route_group_num < 99) AS cnt
        ,s.lat
        ,s.lon
        ,s.serviceqty
        ,s.wastelevelcategory
        ,s.cntrank
        ,s.route_group_num orig_route
        ,coalesce(cn.route_group_num, s.route_group_num) AS route_group_num
        ,min(st_distance(st_makepoint(s.lon, s.lat), st_makepoint(cn.lon, cn.lat))) min_point
    FROM agg_service_route s
    JOIN (
        SELECT DISTINCT wml_id
            ,lat
            ,lon
            ,route_group_num
        FROM agg_service_route
        ) cn ON haversine(s.lat, s.lon, cn.lat, cn.lon) < .75
        AND s.wml_id <> cn.wml_id
    GROUP BY s.zone_id
        ,s.wml_id
        ,s.lat
        ,s.lon
        ,s.cntrank
        ,s.route_group_num
        ,cn.route_group_num
        ,s.serviceqty
        ,s.wastelevelcategory QUALIFY row_number() OVER (
            PARTITION BY s.wml_id ORDER BY cnt DESC
            ) = 1
    )
SELECT DISTINCT agg.zone_id
    ,wml_id AS wml_id
    ,serviceqty
    ,rc.service_cd AS masservicecode
    ,material_type AS wastelevelcategory
    ,rc.route_num
    ,rc.service_day AS serviceday
    ,cntRank
    ,rc.route_group_num
    ,agg.route_group_num AS rout_group_num_agg
    ,rc.occurs
FROM {{ source('reference_ods', 'dim_customer_route_config') }} rc
JOIN nearest_neighbor agg ON agg.zone_id = rc.zone_id
    AND rc.route_group_num = agg.route_group_num
WHERE wml_id IS NOT NULL --and wastelevelcategory = 'RECY'
ORDER BY wml_id
    ,rc.route_num