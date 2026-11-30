{% macro cdm_delta_update_land(model) %}

{%- set upd_tbl = model.database ~ '.ODS.CONTRACT_FILE' -%}

{% set dml %}
	UPDATE {{upd_tbl}} TRGT
	SET TRGT.DELETE_DTM = CURRENT_TIMESTAMP::TIMESTAMP_LTZ
	FROM (
		select
			"[Contract Summary] Normalized Counter Party Legal Entity",
			"[Contract Summary] Master Agreement ID",
			"[Contract Summary] Document Relation",
			max(AUDIT_LOAD_DTM) as audit_load_dtm
		from (
			select * from {{upd_tbl}}
			where delete_dtm is null
			and (
				upper(TRIM("[Contract Summary] Update Type")) = 'DELETE'
				or nullif(trim("[Contract Summary] Normalized Counter Party Legal Entity"),'') is null
				or nullif(trim("[Contract Summary] Master Agreement ID"),'') is null
				or nullif(trim("[Contract Summary] Document Relation"),'') is null
			)
		)
		GROUP BY
			"[Contract Summary] Normalized Counter Party Legal Entity",
			"[Contract Summary] Master Agreement ID",
			"[Contract Summary] Document Relation"
		
		UNION

		select
			"[Contract Summary] Normalized Counter Party Legal Entity",
			"[Contract Summary] Master Agreement ID",
			"[Contract Summary] Document Relation",
			AUDIT_LOAD_DTM as audit_load_dtm
		from {{upd_tbl}}
		where delete_dtm is null
		AND nullif(trim("[Contract Summary] Update Type"),'') is null

	) INPT
	WHERE TRGT.DELETE_DTM IS NULL
	AND EQUAL_NULL(TRGT."[Contract Summary] Normalized Counter Party Legal Entity", INPT."[Contract Summary] Normalized Counter Party Legal Entity")
	AND EQUAL_NULL(TRGT."[Contract Summary] Master Agreement ID", INPT."[Contract Summary] Master Agreement ID")
	AND EQUAL_NULL(TRGT."[Contract Summary] Document Relation", INPT."[Contract Summary] Document Relation")
	AND CASE
		WHEN nullif(trim(TRGT."[Contract Summary] Update Type"),'') is null
		THEN TRGT.AUDIT_LOAD_DTM = INPT.audit_load_dtm
		ELSE TRGT.AUDIT_LOAD_DTM <= INPT.audit_load_dtm
		END
;
{% endset %}

{{ dml }}

{% endmacro %}