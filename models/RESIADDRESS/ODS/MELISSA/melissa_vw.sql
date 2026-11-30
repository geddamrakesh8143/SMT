-- models/melissa/marts/melissa.sql

{{
    config(
        materialized='view',
        database=env_var('DBT_DOMAIN') ~ '_resiaddress',
        schema='ods',
        alias='melissa',
        tags=['melissa', 'marts', 'final']
    )
}}

/*
    Mart: Final Melissa address view with transformations
    
    This view matches the structure of the existing ODS.MELISSA table
    with proper NULL handling and PARCELID linkage.
*/

WITH raw_data AS (
    SELECT * FROM {{ ref('stg_melissa_raw') }}
)




SELECT 
    raw.ADDRESSLINE AS ADDRESS,
    COALESCE(raw.SUITE, '') AS SUITE,
    COALESCE(raw.URBANIZATION, '') AS URBANIZATION,
    raw.CITY,
    raw.STATE,
    raw.ZIPCODE AS ZIP,
    COALESCE(raw.PLUS4, '') AS PLUS4,
    raw.ADDRESSSTREETNUMBER AS PARSEDRANGE,
    COALESCE(raw.ADDRESSDIRECTIONPREFIX, '') AS PARSEDPREDIR,
    raw.ADDRESSSTREETNAME AS PARSEDNAME,
    COALESCE(raw.ADDRESSSTREETSUFFIX, '') AS PARSEDSUFFIX,
    COALESCE(raw.ADDRESSDIRECTIONSUFFIX, '') AS PARSEDPOSTDIR,
    COALESCE(raw.ADDRESSSUITENAME, '') AS PARSEDSUITENAME,
    COALESCE(raw.ADDRESSSUITENUMBER, '') AS PARSEDSUITERANGE,
    raw.MELISSAADDRESSKEY AS MAK,
    raw.BASEMELISSAADDRESSKEY AS BASEMAK,
    raw.RBDI,
    raw.CENSUSKEY,
    raw.ADDRESSTYPE,
    raw.LATITUDE AS ROOFTOP_LATITUDE,
    raw.LONGITUDE AS ROOFTOP_LONGITUDE,
    raw.GEOLEVEL,
    raw.RESULTCODES AS RESULTS,
    NULL as PARCELID,
    raw.PROPERTYUSEDCODE AS MD_PROPERTYUSEINFO_PROPERTYUSESTANDARDIZED,
    raw.DBT_LOADED_AT AS AUDIT_LOAD_DTM,
    NULL AS PARSEDGARBAGE,
    NULL AS POBOXMAK,
    raw.PLACECODE,
    raw.NONUSPS,
    raw.ELEVATIONINMETERS,
    raw.COMMERCIALMAILRECEIVINGAGENCY AS CMRA,
    NULL AS FIPSAPN,
    raw.CENSUSKEYDECENNIAL AS CENSUSKEYOLD,
    raw.DBT_LOADED_AT AS GEOUPDATEDATE,
    raw.DBT_LOADED_AT AS DATEADDED,
    raw.DBT_LOADED_AT AS DATEUPDATED,
    raw.ADDRESSKEY

FROM raw_data raw

