{{
    config(
        materialized='table'
    )
}}
with
parcel_edge as
(
  select * from {{ source('resiaddress_stg', 'parcel_container_edge') }}
),
mega_parcel as
(
    select distinct b.PARCEL_ID, 
		0 AS is_slim, 
		1 AS is_mega 
	from {{ ref('dim_mega_parcel_address') }} a
    join parcel_edge b
    on a.wml_id = b.PARCEL_WML_ID 
),
 slim_parcel as 
(
select parcel_id, 
        1 AS is_slim, 
        0 AS is_mega  
	from {{ ref('fct_slim_parcel_id') }} 
	where is_slim = TRUE
),
non_slim_mega as
(
  select distinct parcel_id, 
        0 AS is_slim, 
        0 AS is_mega  
	from parcel_edge
	where 
	parcel_id not in (select parcel_id from slim_parcel)
	and parcel_id not in (select parcel_id from mega_parcel)
),
combined_data AS (
    SELECT * FROM slim_parcel
    UNION ALL
    SELECT * FROM mega_parcel
    UNION ALL
    SELECT * FROM non_slim_mega
)

SELECT 
    parcel_id,
    MAX(is_slim) AS is_slim,
    MAX(is_mega) AS is_mega
FROM 
    combined_data
GROUP BY 
    parcel_id 
