{{
    config(
        materialized='table'
    )
}}


select distinct
	ab.MARKET_AREA, ab.STATE_NAME, ab.CITY, ab.ZIP_CODE, ab.ADDRESS,  
	ab.ZONE_ID, ab.Zone_Nm, ab.ZONE_TYPE, ab.LAND_USE_CODE_DESC,
	cast(ab.MAS_LATEST_CANCEL_DT as date) as Cancel_Date,
	ab.LAST_CUSTOMER_NAME as Previous_Customer_Name, ab.OWNER_NAME as Customer_Name, 
	'' as Reviewer_Status, '' as Reviewer_Feedback, 
	cast((ifnull((xy.QUANTITY_1),0) + ifnull((xy.QUANTITY_2),0) + ifnull((xy.QUANTITY_3),0) + ifnull((xy.QUANTITY_4),0)) as DECIMAL(12,0)) as service_count,
	concat(xy.QUANTITY_1, ' x ', xy.EQUIPMENT_1, ' ', xy.WASTE_STREAM_1, ' bin on ', xy.ROUTE_1 ) as service_1, xy.EVIDENCE_URL_1, teme1.VENDOR_MEDIA_PAGE as vendor_media_1, tem1.EVENTID as eventid_1,
	concat(xy.QUANTITY_2, ' x ', xy.EQUIPMENT_2, ' ', xy.WASTE_STREAM_2, ' bin on ', xy.ROUTE_2 ) as service_2, xy.EVIDENCE_URL_2, teme2.VENDOR_MEDIA_PAGE as vendor_media_2, tem2.EVENTID as eventid_2,
	concat(xy.QUANTITY_3, ' x ', xy.EQUIPMENT_3, ' ', xy.WASTE_STREAM_3, ' bin on ', xy.ROUTE_3 ) as service_3, xy.EVIDENCE_URL_3, teme3.VENDOR_MEDIA_PAGE as vendor_media_3, tem3.EVENTID as eventid_3,
	concat(xy.QUANTITY_4, ' x ', xy.EQUIPMENT_4, ' ', xy.WASTE_STREAM_4, ' bin on ', xy.ROUTE_4 ) as service_4, xy.EVIDENCE_URL_4, teme4.VENDOR_MEDIA_PAGE as vendor_media_4, tem4.EVENTID as eventid_4,
	ab.APN1, ab.LAT, ab.LON,
	cast(ab.UPDATE_DT as date) as update_date, replace(replace(ab.status,'_AUDIT_IN_PROGRESS',''),'_SEARCH_IN_PROGRESS','') as pda_status, ab.AUDITOR_DECISION_REASON as Audit_Feedback,ab.AUDITOR_SUGGESTED_ADDRESS, ab.wml_id
	from(
	select WML_ID
	  , max(case when rn=1 then WASTE_STREAM end) WASTE_STREAM_1, max(case when rn=1 then EQUIPMENT end) EQUIPMENT_1, max(case when rn=1 then QUANTITY end) QUANTITY_1 , max(case when rn=1 then ROUTE end ) ROUTE_1, max(case when rn=1 then EVIDENCE_URL end) EVIDENCE_URL_1
	  , max(case when rn=2 then WASTE_STREAM end) WASTE_STREAM_2, max(case when rn=2 then EQUIPMENT end) EQUIPMENT_2, max(case when rn=2 then QUANTITY end) QUANTITY_2 , max(case when rn=2 then ROUTE end ) ROUTE_2, max(case when rn=2 then EVIDENCE_URL end) EVIDENCE_URL_2
	  , max(case when rn=3 then WASTE_STREAM end) WASTE_STREAM_3, max(case when rn=3 then EQUIPMENT end) EQUIPMENT_3, max(case when rn=3 then QUANTITY end) QUANTITY_3 , max(case when rn=3 then ROUTE end ) ROUTE_3, max(case when rn=3 then EVIDENCE_URL end) EVIDENCE_URL_3
	  , max(case when rn=4 then WASTE_STREAM end) WASTE_STREAM_4, max(case when rn=4 then EQUIPMENT end) EQUIPMENT_4, max(case when rn=4 then QUANTITY end) QUANTITY_4 , max(case when rn=4 then ROUTE end ) ROUTE_4, max(case when rn=4 then EVIDENCE_URL end) EVIDENCE_URL_4
	 -- , max(case when rn=5 then WASTE_STREAM end) WASTE_STREAM_5, max(case when rn=5 then EQUIPMENT end) EQUIPMENT_5, max(case when rn=5 then QUANTITY end) QUANTITY_5 , max(case when rn=5 then ROUTE end ) ROUTE_5, max(case when rn=5 then EVIDENCE_URL end) EVIDENCE_URL_5
	  from(
		select distinct
		--'PDA_'|| to_char(hash(WML_ID)) WML_ID,
		to_char(WML_ID) WML_ID,
		value:waste_stream::string as WASTE_STREAM,
		value:equipment_name::string as EQUIPMENT,
		value:quantity::string as QUANTITY,
		value:route_id::string as ROUTE,
		value:event_evidence::string as EVIDENCE_URL,
		cast(update_dt as date),
		WML_ID as WML_KEY,
		Row_Number() over (partition BY WML_ID order by WASTE_STREAM,EQUIPMENT,QUANTITY,ROUTE,EVIDENCE_URL ) rn
		from {{ source('pda_ods', 'pda_suspect') }}
		, lateral flatten(input => PARSE_JSON(CONTAINER_INFORMATION))
	  ) group by WML_ID
	) xy 
	join {{ source('pda_ods', 'pda_suspect') }} ab on xy.wml_id = ab.wml_id
	left join (select eventid, media_url from {{ source('3rdeye_ods', 'events_media')}}) as tem1 on tem1.media_url = xy.EVIDENCE_URL_1
	left join (select eventid, media_url from {{ source('3rdeye_ods', 'events_media')}}) as tem2 on tem2.media_url = xy.EVIDENCE_URL_2
	left join (select eventid, media_url from {{ source('3rdeye_ods', 'events_media')}}) as tem3 on tem3.media_url = xy.EVIDENCE_URL_3
	left join (select eventid, media_url from {{ source('3rdeye_ods', 'events_media')}}) as tem4 on tem4.media_url = xy.EVIDENCE_URL_4
	left join (select eventid, VENDOR_MEDIA_PAGE from {{ source('3rdeye_ods', 'events')}}) as teme1 on teme1.eventid = eventid_1
	left join (select eventid, VENDOR_MEDIA_PAGE from {{ source('3rdeye_ods', 'events')}}) as teme2 on teme2.eventid = eventid_2
	left join (select eventid, VENDOR_MEDIA_PAGE from {{ source('3rdeye_ods', 'events')}}) as teme3 on teme3.eventid = eventid_3
	left join (select eventid, VENDOR_MEDIA_PAGE from {{ source('3rdeye_ods', 'events')}}) as teme4 on teme4.eventid = eventid_4
	--left join "PRD_PDA"."ODS"."PDA_SUSPECT_ST_BREADCRUMBS_EXC" as tem1 on xy.wml_id = tem1.wml_id and (tem1.PROPERTY_IMAGE_URL = xy.EVIDENCE_URL_1 or tem1.PSV_IMAGE_URL = xy.EVIDENCE_URL_1 )
	--left join "PRD_PDA"."ODS"."PDA_SUSPECT_ST_BREADCRUMBS_EXC" as tem2 on xy.wml_id = tem2.wml_id and (tem2.PROPERTY_IMAGE_URL = xy.EVIDENCE_URL_2 or tem2.PSV_IMAGE_URL = xy.EVIDENCE_URL_2 )
	--left join "PRD_PDA"."ODS"."PDA_SUSPECT_ST_BREADCRUMBS_EXC" as tem3 on xy.wml_id = tem3.wml_id and (tem3.PROPERTY_IMAGE_URL = xy.EVIDENCE_URL_3 or tem1.PSV_IMAGE_URL = xy.EVIDENCE_URL_3 )
	--left join "PRD_PDA"."ODS"."PDA_SUSPECT_ST_BREADCRUMBS_EXC" as tem4 on xy.wml_id = tem4.wml_id and (tem4.PROPERTY_IMAGE_URL = xy.EVIDENCE_URL_4 or tem2.PSV_IMAGE_URL = xy.EVIDENCE_URL_4 )
	where update_date >= '2023-01-01' 
    and (pda_status in ('ACCEPTED', 'CONFIRMED') or (pda_status = 'REJECTED' and Audit_Feedback  = 'Incorrect Address Valid Suspect')) 
    /*where pda_status not in ('NEW', 'REJECTED','CANCELLED')
	 and ab.ZONE_ID in ('GIS591966', 'GIS594205', 'GIS602198', 'GIS570208', 'GIS567810', 'GIS569815', 'GIS570483', 'GIS569758', 'GIS574819', 
																			   'GIS570725', 'GIS569724', 'GIS593118', 'GIS592622', 'GIS569726', 'GIS558962', 'GIS563362')*/
	group by ab.MARKET_AREA, ab.STATE_NAME, ab.CITY, ab.ZIP_CODE, ab.ADDRESS, ab.APN1, ab.LAT, ab.LON, 
	ab.ZONE_ID, ab.Zone_Nm, ab.ZONE_TYPE, ab.LAND_USE_CODE_DESC,
	Cancel_Date, Previous_Customer_Name, Customer_Name, 
	service_1, xy.EVIDENCE_URL_1, vendor_media_1, eventid_1,
	service_2, xy.EVIDENCE_URL_2, vendor_media_2, eventid_2,
	service_3, xy.EVIDENCE_URL_3, vendor_media_3, eventid_3,
	service_4, xy.EVIDENCE_URL_4, vendor_media_4, eventid_4,
	xy.WASTE_STREAM_1, xy.EQUIPMENT_1, xy.QUANTITY_1, xy.ROUTE_1, xy.EVIDENCE_URL_1, 
	xy.WASTE_STREAM_2, xy.EQUIPMENT_2, xy.QUANTITY_2, xy.ROUTE_2, xy.EVIDENCE_URL_2, 
	xy.WASTE_STREAM_3, xy.EQUIPMENT_3, xy.QUANTITY_3, xy.ROUTE_3, xy.EVIDENCE_URL_3, 
	xy.WASTE_STREAM_4, xy.EQUIPMENT_4, xy.QUANTITY_4, xy.ROUTE_4, xy.EVIDENCE_URL_4, 
	update_date, pda_status, Audit_Feedback,ab.AUDITOR_SUGGESTED_ADDRESS, ab.wml_id
	order by ab.MARKET_AREA, ab.ZONE_ID, ab.STATE_NAME, ab.ZIP_CODE, ab.address, ab.wml_id	