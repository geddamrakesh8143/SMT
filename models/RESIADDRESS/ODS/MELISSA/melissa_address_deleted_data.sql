{{
    config(
        materialized='incremental',
        database=env_var('DBT_DOMAIN') ~ '_resiaddress',
        schema='ods',
        alias='melissa_address_deleted_data',
        tags=['melissa', 'monthly', 'deletion'],
        unique_key='MAK',
        on_schema_change='append_new_columns'
    )
}}



WITH current_addresses AS (
    SELECT MELISSAADDRESSKEY
    FROM {{ ref('stg_melissa_raw') }}
),

previous_addresses AS (
    SELECT * 
    FROM {{ ref('stg_melissa_raw_previous') }}
),

linkage_data AS (
    SELECT * 
    FROM {{ source('resiaddress_stg', 'MELISSA_LINKAGE_TABLE') }}
),

-- Find addresses that existed in previous month but NOT in current month
deleted_addresses AS (
    SELECT prev.*
    FROM previous_addresses prev
    WHERE NOT EXISTS (
        SELECT 1 
        FROM current_addresses curr
        WHERE curr.MELISSAADDRESSKEY = prev.MELISSAADDRESSKEY
    )
)

SELECT 
    -- Core address fields (matching table structure exactly)
    del.ADDRESSLINE AS ADDRESS,
    COALESCE(del.SUITE, '') AS SUITE,
    COALESCE(del.URBANIZATION, '') AS URBANIZATION,
    del.CITY,
    del.STATE,
    del.ZIPCODE AS ZIP,
    COALESCE(del.PLUS4, '') AS PLUS4,
    
    -- Parsed address components
    del.ADDRESSSTREETNUMBER AS PARSEDRANGE,
    COALESCE(del.ADDRESSDIRECTIONPREFIX, '') AS PARSEDPREDIR,
    del.ADDRESSSTREETNAME AS PARSEDNAME,
    COALESCE(del.ADDRESSSTREETSUFFIX, '') AS PARSEDSUFFIX,
    COALESCE(del.ADDRESSDIRECTIONSUFFIX, '') AS PARSEDPOSTDIR,
    COALESCE(del.ADDRESSSUITENAME, '') AS PARSEDSUITENAME,
    COALESCE(del.ADDRESSSUITENUMBER, '') AS PARSEDSUITERANGE,
    
    -- Primary keys
    del.MELISSAADDRESSKEY AS MAK,
    del.BASEMELISSAADDRESSKEY AS BASEMAK,
    
    -- Address metadata
    del.RBDI,
    del.CENSUSKEY,
    del.ADDRESSTYPE,
    
    -- Geographic coordinates (FLOAT type)
    del.LATITUDE AS ROOFTOP_LATITUDE,
    del.LONGITUDE AS ROOFTOP_LONGITUDE,
    del.GEOLEVEL,
    
    -- Result codes
    del.RESULTCODES AS RESULTS,
    
    -- Linkage - get PARCELID if available
    link.PARCELID,
    
    -- Property information
    del.PROPERTYUSEDCODE AS MD_PROPERTYUSEINFO_PROPERTYUSESTANDARDIZED,
    
    -- Timestamp (TIMESTAMP_LTZ type)
    del.DBT_LOADED_AT AS AUDIT_LOAD_DTM,
    
    -- Additional fields
    '' AS PARSEDGARBAGE,
    '' AS POBOXMAK,
    
    -- Geographic metadata
    del.PLACECODE,
    del.NONUSPS,
    del.ELEVATIONINMETERS,  -- FLOAT type
    
    -- CMRA flag
    del.COMMERCIALMAILRECEIVINGAGENCY AS CMRA,
    
    -- FIPS code
    '' AS FIPSAPN,
    
    -- Census data
    del.CENSUSKEYDECENNIAL AS CENSUSKEYOLD,
    
    -- Update timestamps (VARCHAR in target table)
    CAST(del.DBT_LOADED_AT AS VARCHAR) AS GEOUPDATEDATE,
    CAST(del.DBT_LOADED_AT AS VARCHAR) AS DATEADDED,
    CAST(del.DBT_LOADED_AT AS VARCHAR) AS DATEUPDATED,
    
    -- Address key
    del.ADDRESSKEY

FROM deleted_addresses del

LEFT JOIN linkage_data link
    ON del.MELISSAADDRESSKEY = link.MELISSAADDRESSKEY

{% if is_incremental() %}
-- Only insert new deletions (not already in archive)
WHERE del.MELISSAADDRESSKEY NOT IN (
    SELECT MAK 
    FROM {{ this }}
)
{% endif %}