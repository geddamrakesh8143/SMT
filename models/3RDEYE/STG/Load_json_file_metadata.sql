{{ config(materialized='view', schema='STG' ~ var('schema_suffix', '')) }}

{#
  Discovery driver (VIEW) -- Matillion-faithful WATERMARK walk, in the FOLDER's timezone.

  This is the Matillion ORCH_____05 model, kept deliberately simple:

      do_get_last(JV_TABLE, JV_COLUMN)  ->  select max(...)  ->  JV_SUBFOLDER_PRIOR
      do_allfiles_folders(..., PRIOR)   ->  the subfolders after the mark
      JV_SUBFOLDER_LATEST               ->  skip the unfinished (in-progress) folder
      JV_SUBFOLDER_LIMIT_01             ->  cap per run (-1 = unlimited)

  Each run walks forward from the mark, loads at most discover_max_subfolders hourly folders,
  and the mark advances on its own. Nothing to edit by hand: a backlog is cleared over
  successive runs, and once caught up each run picks up the hour that just closed.

  RETAINED FROM THE 2026-08-18 FIX -- do not revert this:
    S3 folders are named in the feed's LOCAL time (America/Chicago) but dbt's run_started_at
    is UTC (~5h ahead). Deriving folder names from UTC read each folder ~5 hours too early --
    it treated the current, still-filling Central hour as complete, captured only its first
    few minutes, and the mark then stranded everything that landed after. (Observed live: at
    20:10 Central it enqueued 20/21/22/23/00 -- folder 20 in-progress, the rest future/empty --
    and skipped the last COMPLETE folder 19.)
    Fix: derive "now" from Snowflake CURRENT_TIMESTAMP converted to the folder timezone --
    exactly what Matillion did (its CURRENT_TIMESTAMP was the account's Central time).

  THE LAG (discover_lag_hours, default 3). A pure max() mark can only move forward, so a file
  landing in an hour after that hour is passed would be lost. Rather than bolt on a separate
  look-back pass, the window simply STARTS 3 hours behind the mark: every run re-covers the
  last 3 completed hours and then continues forward. Re-covering is nearly free -- the load
  step COPYs WITHOUT force, so Snowflake load history skips files already in the buffer and
  ingests only late arrivals (Matillion parity: S3 Load Force Load = False -> _ITM).
  Set discover_lag_hours: 0 for a strict forward-only mark with no re-scan at all.

  THE MARK. Held in STG.SUBFOLDER_MARK, created via CREATE TABLE IF NOT EXISTS and therefore
  deliberately OUTSIDE dbt's materialization, so `--full-refresh` cannot drop it and reset
  progress (same reasoning as the S3 buffer). Insert-only; the mark is max(SUBFOLDER).

  It advances from the PREVIOUS run's queue rows that reached LOAD_STATUS = 'LOADED', read
  before the queue is truncated. If the load step failed, rows stay PENDING, the mark does not
  move, and the next run re-walks the same window -- retry is automatic. The load step marks
  folders LOADED in subfolder order, so a run that dies halfway leaves a contiguous block and
  the mark lands exactly at the failure point.

  Vars:
    discover_folder_tz       timezone the S3 folders are named in (default America/Chicago).
    discover_lag_hours       hours to re-cover behind the mark each run (default 3; 0 = none).
    discover_max_subfolders  cap on folders enqueued per run (default 24; <= 0 = unlimited).
    discover_floor           'YYYYMMDD/HH' starting point, used ONLY when no mark exists yet.

  TO (RE)LOAD FROM A GIVEN POINT -- this replaces the old discover_days backfill. Set the mark
  and let it walk; the cap keeps each run bounded and load history keeps the re-scan cheap:

      insert into <DOMAIN>_3RDEYE.STG.SUBFOLDER_MARK (SUBFOLDER, UPDATED_DTM)
      select '20260814/23', current_timestamp();

  (Only a HIGHER value takes effect, since the mark is max(). To move it BACKWARD, delete the
  higher rows first: delete from ...SUBFOLDER_MARK where SUBFOLDER > '20260814/23';)
#}

{% set metadata_fqn = env_var("DBT_DOMAIN") ~ '_3RDEYE.STG' ~ var('schema_suffix', '') ~ '.JSON_FILE_METADATA' %}
{% set mark_fqn     = env_var("DBT_DOMAIN") ~ '_3RDEYE.STG' ~ var('schema_suffix', '') ~ '.SUBFOLDER_MARK' %}
{% set folder_tz    = var('discover_folder_tz', 'America/Chicago') %}
{% set lag_hours    = var('discover_lag_hours', 3) | int %}
{% set cap          = var('discover_max_subfolders', 24) | int %}

{% if execute %}

  {# stamp this job run's shared audit id (read by all LND/ODS models) #}
  {% do set_run_audit_id() %}

  {# ---- the mark lives outside dbt's materialization: --full-refresh must not reset it ---- #}
  {% do run_query(
       "create table if not exists " ~ mark_fqn ~
       " (SUBFOLDER varchar, UPDATED_DTM timestamp_ntz)"
  ) %}

  {% set mark_res = run_query("select max(SUBFOLDER) from " ~ mark_fqn) %}
  {% set mark = (mark_res.rows[0][0] if (mark_res and mark_res.rows | length > 0) else none) %}

  {# ---- advance the mark from the PREVIOUS run, BEFORE the queue is wiped ---- #}
  {% set q_present = run_query(
       "select count(*) from " ~ env_var("DBT_DOMAIN") ~ "_3RDEYE.INFORMATION_SCHEMA.TABLES"
       ~ " where table_schema = 'STG" ~ (var('schema_suffix','') | upper) ~ "'"
       ~ " and table_name = 'JSON_FILE_METADATA'"
  ) %}

  {% if q_present and (q_present.rows[0][0] | int) > 0 %}
    {% set done_res = run_query(
         "select max(SUBFOLDER) from " ~ metadata_fqn ~ " where LOAD_STATUS = 'LOADED'"
    ) %}
    {% set done = (done_res.rows[0][0] if (done_res and done_res.rows | length > 0) else none) %}
    {# string compare is safe: 'YYYYMMDD/HH' is fixed-width and lexicographically ordered #}
    {% if done and ((mark is none) or ((done | string) > (mark | string))) %}
      {% do run_query(
           "insert into " ~ mark_fqn ~ " (SUBFOLDER, UPDATED_DTM) select '"
           ~ done ~ "', current_timestamp()"
      ) %}
      {% do log("mark advanced: " ~ (mark if mark else '<none>') ~ " -> " ~ done, info=true) %}
      {% set mark = done %}
    {% endif %}
  {% endif %}

  {# wipe the per-run subfolder queue #}
  {% do run_query("TRUNCATE TABLE IF EXISTS " ~ metadata_fqn) %}

  {# ---- current time IN THE FOLDER TIMEZONE (NOT dbt's UTC run_started_at) ---- #}
  {% set now_res = run_query(
       "select to_char(convert_timezone('" ~ folder_tz ~ "', current_timestamp()), 'YYYYMMDD/HH24')") %}
  {% set now_folder = now_res.rows[0][0] %}
  {% set now_dt = modules.datetime.datetime.strptime(now_folder, '%Y%m%d/%H') %}
  {# last COMPLETED hour -- the in-progress folder is never enqueued (JV_SUBFOLDER_LATEST) #}
  {% set end_dt = now_dt - modules.datetime.timedelta(hours=1) %}

  {# ---- window start: mark + 1h, pulled back by the lag ---- #}
  {% set start_dt = none %}
  {% if mark %}
    {% set start_dt = modules.datetime.datetime.strptime(mark | string | trim, '%Y%m%d/%H')
                      + modules.datetime.timedelta(hours=1)
                      - modules.datetime.timedelta(hours=lag_hours) %}
  {% elif var('discover_floor', none) is not none %}
    {% set start_dt = modules.datetime.datetime.strptime(
                        var('discover_floor') | string | trim, '%Y%m%d/%H') %}
    {% do log("no mark yet -> starting from discover_floor " ~ var('discover_floor'), info=true) %}
  {% else %}
    {% do exceptions.raise_compiler_error(
         "No mark in " ~ mark_fqn ~ " and no discover_floor given, so there is no starting point. "
         ~ "Seed it once with:  --vars '{discover_floor: YYYYMMDD/HH}'  (the first hour to load), "
         ~ "or insert a row into " ~ mark_fqn ~ " directly.") %}
  {% endif %}

  {% set subs = [] %}

  {% if start_dt > end_dt %}
    {% do log("caught up: next folder " ~ start_dt.strftime('%Y%m%d/%H')
              ~ " is past the last completed hour " ~ end_dt.strftime('%Y%m%d/%H')
              ~ " -- nothing to enqueue", info=true) %}
  {% else %}
    {% set window = (((end_dt - start_dt).total_seconds() / 3600) | int) + 1 %}
    {% set take = window if (cap <= 0 or window < cap) else cap %}
    {% for x in range(take) %}
      {% do subs.append((start_dt + modules.datetime.timedelta(hours=x)).strftime('%Y%m%d/%H')) %}
    {% endfor %}
    {% do log("walk " ~ start_dt.strftime('%Y%m%d/%H') ~ " .. " ~ end_dt.strftime('%Y%m%d/%H')
              ~ " (" ~ window ~ " hour(s) outstanding, lag " ~ lag_hours ~ "h); taking "
              ~ take ~ " this run" ~ (" (cap " ~ cap ~ ")" if cap > 0 else " (uncapped)")
              ~ ", " ~ (window - take) ~ " remaining after this run. "
              ~ "now(folder-tz)=" ~ now_folder ~ ", in-progress folder dropped.", info=true) %}
  {% endif %}

  {# ---- enqueue as PENDING ---- #}
  {% if subs | length > 0 %}
    {% set vals = [] %}
    {% for sf in subs %}
      {% do vals.append("('" ~ sf ~ "','PENDING',current_timestamp())") %}
    {% endfor %}
    {% do run_query(
         "insert into " ~ metadata_fqn ~ " (SUBFOLDER, LOAD_STATUS, DISCOVERED_DTM) values "
         ~ (vals | join(','))
    ) %}
  {% endif %}

{% endif %}

select * from {{ ref('JSON_FILE_METADATA') }}
