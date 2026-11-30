-- models/melissa/staging/stg_melissa_raw.sql

{{
    config(
        materialized='table',
        database=env_var('DBT_DOMAIN') ~ '_resiaddress',
        schema='stg',
        alias='melissa_raw_previous',
        tags=['melissa', 'monthly', 'staging'],
        full_refresh=true
    )
}}

/*
    Staging: Raw snapshot of Melissa address data
    
    Source: DS_WASTE_MANAGEMENT.PUBLIC.WM_ADDRESS_VIEW (external share)
    Target: {{ env_var('DBT_DOMAIN') }}_RESIADDRESS.ODS.MELISSA_RAW
    Refresh: Monthly
    
    Note: Column names match exactly as they appear in the shared view
*/

SELECT 
    -- Primary keys
    CAST(MELISSAADDRESSKEY          AS VARCHAR(40))         AS MELISSAADDRESSKEY,
    CAST(BASEMELISSAADDRESSKEY      AS VARCHAR(40))         AS BASEMELISSAADDRESSKEY,
    
    -- Core address fields
    CAST(ADDRESSLINE                AS VARCHAR(50))         AS ADDRESSLINE,
    CAST(SUITE                      AS VARCHAR(100))        AS SUITE,
    CAST(URBANIZATION               AS VARCHAR(100))        AS URBANIZATION,
    CAST(CITY                       AS VARCHAR(35))         AS CITY,
    CAST(STATE                      AS VARCHAR(2))          AS STATE,
    CAST(ZIPCODE                    AS VARCHAR(5))          AS ZIPCODE,
    CAST(PLUS4                      AS VARCHAR(4))          AS PLUS4,
    CAST(ADDRESSKEY                 AS VARCHAR(16))         AS ADDRESSKEY,
    
    -- Parsed address components
    CAST(ADDRESSSTREETNUMBER        AS VARCHAR(10))         AS ADDRESSSTREETNUMBER,
    CAST(ADDRESSDIRECTIONPREFIX     AS VARCHAR(5))          AS ADDRESSDIRECTIONPREFIX,
    CAST(ADDRESSSTREETNAME          AS VARCHAR(40))         AS ADDRESSSTREETNAME,
    CAST(ADDRESSSTREETSUFFIX        AS VARCHAR(10))         AS ADDRESSSTREETSUFFIX,
    CAST(ADDRESSDIRECTIONSUFFIX     AS VARCHAR(5))          AS ADDRESSDIRECTIONSUFFIX,
    CAST(ADDRESSSUITENAME           AS VARCHAR(10))         AS ADDRESSSUITENAME,
    CAST(ADDRESSSUITENUMBER         AS VARCHAR(10))         AS ADDRESSSUITENUMBER,
    
    -- Address metadata
    BASERECORD,
    CAST(RESULTCODES                AS VARCHAR(16777216))   AS RESULTCODES,
    CAST(ADDRESSTYPE                AS VARCHAR(1))          AS ADDRESSTYPE,
    CAST(RBDI                       AS VARCHAR(1))          AS RBDI,
    CAST(COMMERCIALMAILRECEIVINGAGENCY AS VARCHAR(16777216)) AS COMMERCIALMAILRECEIVINGAGENCY,
    CAST(PLACECODE                  AS VARCHAR(40))         AS PLACECODE,
    CAST(NONUSPS                    AS VARCHAR(16777216))   AS NONUSPS,
    
    -- Geographic fields
    CAST(LATITUDE                   AS FLOAT)               AS LATITUDE,
    CAST(LONGITUDE                  AS FLOAT)               AS LONGITUDE,
    CAST(GEOLEVEL                   AS VARCHAR(1))          AS GEOLEVEL,
    CAST(CENSUSKEY                  AS VARCHAR(16))         AS CENSUSKEY,
    CAST(CENSUSKEYDECENNIAL         AS VARCHAR(15))         AS CENSUSKEYDECENNIAL,
    CAST(ELEVATIONINMETERS          AS FLOAT)               AS ELEVATIONINMETERS,
    CAST(COUNTY                     AS VARCHAR(100))        AS COUNTY,
    CAST(CONGRESSIONALDISTRICT      AS VARCHAR(2))          AS CONGRESSIONALDISTRICT,
    
    -- Property fields
    CAST(PROPERTYUSEDCODE           AS VARCHAR(3))          AS PROPERTYUSEDCODE,
    CAST(COMPANYFLAG                AS VARCHAR(1))          AS COMPANYFLAG,
    
    -- Owner fields (Party Owner 1)
    CAST(PARTYOWNER1NAMEFULL        AS VARCHAR(650))        AS PARTYOWNER1NAMEFULL,
    CAST(PARTYOWNER1NAMEFIRST       AS VARCHAR(200))        AS PARTYOWNER1NAMEFIRST,
    CAST(PARTYOWNER1NAMEMIDDLE      AS VARCHAR(200))        AS PARTYOWNER1NAMEMIDDLE,
    CAST(PARTYOWNER1NAMELAST        AS VARCHAR(200))        AS PARTYOWNER1NAMELAST,
    CAST(PARTYOWNER1NAMESUFFIX      AS VARCHAR(50))         AS PARTYOWNER1NAMESUFFIX,
    
    -- Owner fields (Party Owner 2)
    CAST(PARTYOWNER2NAMEFULL        AS VARCHAR(650))        AS PARTYOWNER2NAMEFULL,
    CAST(PARTYOWNER2NAMEFIRST       AS VARCHAR(200))        AS PARTYOWNER2NAMEFIRST,
    CAST(PARTYOWNER2NAMEMIDDLE      AS VARCHAR(200))        AS PARTYOWNER2NAMEMIDDLE,
    CAST(PARTYOWNER2NAMELAST        AS VARCHAR(200))        AS PARTYOWNER2NAMELAST,
    CAST(PARTYOWNER2NAMESUFFIX      AS VARCHAR(50))         AS PARTYOWNER2NAMESUFFIX,
    
    -- DBT metadata - track when this was loaded
    CURRENT_TIMESTAMP()::TIMESTAMP_LTZ(9)                  AS DBT_LOADED_AT


FROM {{ source('ds_waste_management_public', 'wm_address_previous_view') }}


-- Data quality filter - exclude records with NULL coordinates
WHERE LATITUDE IS NOT NULL 
  AND LONGITUDE IS NOT NULL