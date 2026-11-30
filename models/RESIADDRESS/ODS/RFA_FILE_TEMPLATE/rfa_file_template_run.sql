
{{ config(materialized="ephemeral") }}

{% set config_dict = {
    "target_database": env_var("DBT_DOMAIN") ~ "_RESIADDRESS",
    "target_schema": "ODS",
} %}

{{ ingest_csv_file_sharepoint_to_snf(

    '[

        {

            "input_site_id": "wmgmt.sharepoint.com,3c585bf6-6acf-47aa-a773-ba16f8d4e9d4,1c29fa79-c222-4354-a9de-bbbfdc2e3055",

            "input_drive_name": "Documents",

            "input_file_path": "RFA_TEMPLATES",

            "input_file_name": "Gulf_Coast_RFA_Updated.xlsx",

            "input_sheet_index": "Data Collection",

            "input_skip_first_row": true,

            "output_table_name": "RFA_FILE_TEMPLATE"

        }

    ]',

    config_dict | tojson

) }}