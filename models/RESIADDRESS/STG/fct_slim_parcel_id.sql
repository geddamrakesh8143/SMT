{{ config(
    materialized='table',
    unique_key='PARCEL_ID'
) }}


--convert parcel wkt details to geography
WITH parcels AS (
    SELECT
        PARCEL_ID,
        -- Convert WKT to GEOGRAPHY
        ST_GEOGFROMTEXT(PARCEL_SHAPEWKT) AS PARCEL_GEOMETRY
    FROM
        {{ source('resiaddress_stg', 'parcel_container_edge') }}
   -- {% if is_incremental() %}
   --     WHERE PARCEL_ID NOT IN (
   --         SELECT DISTINCT PARCEL_ID 
   --         FROM {{ this }}
   --     )
   -- {% endif %}
),

--calculating the aspect ratio
aspect_ratio AS (
    SELECT
        PARCEL_ID,
        CASE
            WHEN PARCEL_GEOMETRY IS NULL THEN NULL
            ELSE 
                CAST(ST_XMax(PARCEL_GEOMETRY) - ST_XMin(PARCEL_GEOMETRY) AS FLOAT) / 
                NULLIF(CAST(ST_YMax(PARCEL_GEOMETRY) - ST_YMin(PARCEL_GEOMETRY) AS FLOAT), 0)
        END AS aspect_ratio
    FROM parcels
),
--calculating area of the parcel
area AS (
    SELECT
        PARCEL_ID,
        CASE
            WHEN PARCEL_GEOMETRY IS NULL THEN NULL
            ELSE ST_Area(PARCEL_GEOMETRY)
        END AS area_square_meters
    FROM parcels
),

--calculating if a parcel is slim based on aspect ratio and area of the parcel
slim_parcels AS (
    SELECT
        a.PARCEL_ID,
        a.aspect_ratio,
        b.area_square_meters AS area,
        CASE
            WHEN --a.aspect_ratio IS NULL OR b.area_square_meters IS NULL THEN FALSE
            --ELSE 
                (a.aspect_ratio >= 3 OR a.aspect_ratio <= 1 / 3) THEN TRUE
            ELSE FALSE
        END AS is_slim
    FROM aspect_ratio a
    JOIN area b ON a.PARCEL_ID = b.PARCEL_ID

)

SELECT DISTINCT
    PARCEL_ID,
    is_slim AS IS_SLIM,
    aspect_ratio AS ASPECT_RATIO,
    area AS AREA
FROM slim_parcels
