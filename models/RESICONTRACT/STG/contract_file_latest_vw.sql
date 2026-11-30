{{
    config(
        materialized="view"
    )
}}

with resicontract_stg_contract_file_vw as (
    select * from {{ ref('contract_file_vw') }}
    where delete_dtm is null
    and contract_summary_normalized_counter_party_legal_entity_name is not null
	and contract_summary_master_agreement_id is not null
    and contract_summary_document_relation_cd is not null
    and upper(CONTRACT_SUMMARY_UPDATE_TYPE_CD) = 'UPDATE'
),

first_pass as (
    SELECT
        case
            when contract_summary_document_relation_cd ilike '%.%' then
            upper(contract_summary_normalized_counter_party_legal_entity_name||'-'||contract_summary_master_agreement_id||'-----\n'||contract_summary_document_relation_cd)
            else
            upper(contract_summary_normalized_counter_party_legal_entity_name||'-'||contract_summary_master_agreement_id||'-'||contract_summary_document_relation_cd)
            end as contract_id,
        upper(contract_summary_normalized_counter_party_legal_entity_name||'-'||contract_summary_master_agreement_id||'-'||SPLIT_PART(contract_summary_document_relation_cd, '.', 1)) as contract_rnk_id,
        *
    FROM resicontract_stg_contract_file_vw
    qualify rank() over (
        partition by contract_id
        order by audit_load_dtm desc nulls last
    ) = 1
)

select
    *
from first_pass
qualify rank() over (
    partition by
        contract_summary_normalized_counter_party_legal_entity_name,
        contract_summary_master_agreement_id
    order by SPLIT_PART(contract_summary_document_relation_cd, '.', 1) desc
) = 1