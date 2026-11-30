{# Subfolder-level work QUEUE for the bulk-COPY design. ONE row per SUBFOLDER (hour) to
   load -- NOT one row per file -- so it stays tiny even when a folder holds 500k+ files.
   Truncated + refilled each run by Load_json_file_metadata (discovery); the load step
   COPYs each PENDING subfolder into _RDM_LOAD then marks it LOADED.
   Per-run scratchpad -> transient (no fail-safe needed). #}
{# materialized='table' (not incremental): CREATE OR REPLACE each run, so a schema change
   is adopted automatically (no manual --full-refresh in any env). It's a transient per-run
   queue, so rebuilding it each run is exactly the intent. #}
{# ENQUEUE_SOURCE records WHY each subfolder was enqueued:
     RESUME   - bounded catch-up window, walking forward from the resume mark.
     LOOKBACK - rolling re-scan of recent completed hours (straggler insurance).
     BACKFILL - explicit discover_days override.
   Discovery advances the resume mark from LOADED rows tagged RESUME only. That distinction
   is load-bearing: LOOKBACK rows are always at the frontier (today), so letting them move the
   mark would teleport it past an unprocessed backlog and silently skip it. #}
{{ config(
    materialized='table',
    transient=true,
    schema='STG' ~ var('schema_suffix', '')
) }}

select
  cast(null as varchar)       as SUBFOLDER,      -- YYYYMMDD/HH
  cast(null as varchar)       as LOAD_STATUS,     -- PENDING | LOADED | ERROR
  cast(null as varchar)       as ENQUEUE_SOURCE,  -- RESUME | LOOKBACK | BACKFILL
  cast(null as timestamp_ntz) as DISCOVERED_DTM,
  cast(null as timestamp_ntz) as LOADED_DTM,
  cast(null as varchar)       as ERROR_MESSAGE
where 1=0
