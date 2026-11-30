{{
    config(
        materialized='incremental',
		unique_key=['SITEIDCOMPANYCODEEVENTTYPELOB'],
		incremental_strategy='merge',
        alias='E2E_AUDIT_RULES',
        post_hook= "{{s3_archive('E2E_ARCHIVE/E2E_AUDIT_RULES/', 'E2E_AUDIT_RULES/')}}"
    )
}}

with lnd AS (

SELECT
    AUDITFLAG as AUDIT_FLG,
    COMPANYCODE,
    CUSTOMERTYPE,
    EVENTTYPE,
    EVENTTYPENAME,
    LOB,
    LOBNAME as LINEOFBUSINESS,
    MODIFIEDDATE,
    MODIFIEDUSER,
    SITEID as SITE_ID,
    SITEIDCOMPANYCODEEVENTTYPELOB
FROM LND.E2E_AUDIT_RULES
 
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY SITEIDCOMPANYCODEEVENTTYPELOB
    ORDER BY MODIFIEDDATE DESC
) = 1

)

SELECT 
    src.*,

    {% if is_incremental() %}
        coalesce(tgt.create_dtm, current_timestamp()) as create_dtm,
    {% else %}
        current_timestamp() as create_dtm,
    {% endif %}

    {% if is_incremental() %}
        case
            when tgt.SITEIDCOMPANYCODEEVENTTYPELOB is null then NULL
             
            when hash(
                  coalesce(cast(src.AUDIT_FLG as string), ''),
                  coalesce(cast(src.COMPANYCODE as string), ''),
                  coalesce(cast(src.CUSTOMERTYPE as string), ''),
                  coalesce(cast(src.EVENTTYPE as string), ''),
                  coalesce(cast(src.EVENTTYPENAME as string), ''),
                  coalesce(cast(src.LOB as string), ''),
                  coalesce(cast(src.LINEOFBUSINESS as string), ''),
                  coalesce(to_varchar(src.MODIFIEDDATE), ''),
                  coalesce(cast(src.MODIFIEDUSER as string), ''),
                  coalesce(cast(src.SITE_ID as string), '')

            )
            != hash(
                  coalesce(cast(tgt.AUDIT_FLG as string), ''),
                  coalesce(cast(tgt.COMPANYCODE as string), ''),
                  coalesce(cast(tgt.CUSTOMERTYPE as string), ''),
                  coalesce(cast(tgt.EVENTTYPE as string), ''),
                  coalesce(cast(tgt.EVENTTYPENAME as string), ''),
                  coalesce(cast(tgt.LOB as string), ''),
                  coalesce(cast(tgt.LINEOFBUSINESS as string), ''),
                  coalesce(to_varchar(tgt.MODIFIEDDATE), ''),
                  coalesce(cast(tgt.MODIFIEDUSER as string), ''),
                  coalesce(cast(tgt.SITE_ID as string), '')
            )
            then current_timestamp()
            else tgt.modify_dtm
        end as modify_dtm
    {% else %}   
        NULL as modify_dtm
    {% endif %}

from lnd src

{% if is_incremental() %}
    left join {{ this }} tgt 
        on src.SITEIDCOMPANYCODEEVENTTYPELOB = tgt.SITEIDCOMPANYCODEEVENTTYPELOB
{% endif %}