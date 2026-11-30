{{ config(
    materialized = 'table',
    alias        = 'CORELOGIC_MARKETPLACE_SOLR_EXPORT'
) }}

WITH base AS (

    SELECT
        *,
        {{ env_var('DBT_DOMAIN') }}_RESIADDRESS.PUBLIC.QUAD_KEY(LATITUDE, LONGITUDE) AS quad_id

    FROM DS_CORELOGIC_0C47D190.CORELOGIC.WASTE_MANAGEMENT_SPATIAL_RECORD_DOMAIN_V1

    WHERE LONGITUDE IS NOT NULL
      AND LATITUDE IS NOT NULL
      AND TYPE_CODE != 'ACQ'

)

SELECT

    {{ env_var('DBT_DOMAIN') }}_RESIADDRESS.PUBLIC.GEN_WML_ID(
        quad_id || '-' || UPPER(COALESCE(TRIM(ADDR), ''))
    ) AS wml_id,

    CAST(PARCEL_ID AS VARCHAR) AS id,

    COALESCE(TRIM(STATE_CODE), '') AS state_code,

    COALESCE(TRIM(CNTY_CODE), '') AS cnty_code,

    COALESCE(TRIM(APN), '') AS apn,

    COALESCE(TRIM(APN2), '') AS apn2,

    CASE
    -- No second owner
    WHEN NULLIF(TRIM(OWN2_LAST), '') IS NULL
         AND NULLIF(TRIM(OWN2_FRST), '') IS NULL
    THEN
        TRIM(
            REPLACE(COALESCE(OWN1_LAST, ''), ',', '')
            || CASE
                WHEN NULLIF(TRIM(OWN1_FRST), '') IS NOT NULL
                THEN ', ' || TRIM(OWN1_FRST)
                ELSE ''
               END
        )

    -- Same last name: don't repeat OWN2_LAST
    WHEN UPPER(TRIM(COALESCE(OWN2_LAST, '')))
         = UPPER(TRIM(COALESCE(OWN1_LAST, '')))
         AND NULLIF(TRIM(OWN2_FRST), '') IS NOT NULL
    THEN
        TRIM(
            REPLACE(COALESCE(OWN1_LAST, ''), ',', '')
            || CASE
                WHEN NULLIF(TRIM(OWN1_FRST), '') IS NOT NULL
                THEN ', ' || TRIM(OWN1_FRST)
                ELSE ''
               END
            || ' & ' || TRIM(OWN2_FRST)
        )

    -- Different last names
    ELSE
        TRIM(
            REPLACE(COALESCE(OWN1_LAST, ''), ',', '')
            || CASE
                WHEN NULLIF(TRIM(OWN1_FRST), '') IS NOT NULL
                THEN ', ' || TRIM(OWN1_FRST)
                ELSE ''
               END
            || CASE
                WHEN NULLIF(TRIM(OWN2_LAST), '') IS NOT NULL
                THEN ' & ' || REPLACE(TRIM(OWN2_LAST), ',', '')
                ELSE ''
               END
            || CASE
                WHEN NULLIF(TRIM(OWN2_FRST), '') IS NOT NULL
                THEN ', ' || TRIM(OWN2_FRST)
                ELSE ''
               END
        )
END AS owner,

    COALESCE(TRIM(ADDR), '') AS addr,

    COALESCE(TRIM(CITY), '') AS city,

    COALESCE(TRIM(STATE), '') AS state,

    COALESCE(TRIM(ZIP), '') AS zip,

    COALESCE(TRIM(STD_ADDR), '') AS std_addr,

    COALESCE(TRIM(STD_CITY), '') AS std_city,

    COALESCE(TRIM(STD_STATE), '') AS std_state,

    COALESCE(TRIM(STD_ZIP), '') AS std_zip,

    COALESCE(TRIM(LAND_USE), '') AS land_use,

    COALESCE(TRIM(PROP_IND), '') AS prop_ind,

    CAST(LONGITUDE AS VARCHAR) AS lon,

    CAST(LATITUDE AS VARCHAR) AS lat,

    COALESCE(TRIM(quad_id), '') AS quad_id,

    COALESCE(
        {{ env_var('DBT_DOMAIN') }}_RESIADDRESS.PUBLIC.WKT_COORD_HASH(GEOMETRY_WKT),
        ''
    ) AS shape

FROM base