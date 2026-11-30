{{ config(materialized="ephemeral") }}

{% set config_dict = {
    "target_database": env_var('DBT_DOMAIN') ~ "_REFERENCE",
    "target_schema": "STG"
} %}

{{ ingest_csv_file_sharepoint_to_snf(
    '[
        {
            "input_site_id": "wmgmt.sharepoint.com,3c585bf6-6acf-47aa-a773-ba16f8d4e9d4,1c29fa79-c222-4354-a9de-bbbfdc2e3055",
            "input_drive_name": "Documents",
            "input_file_path": "CUSTOMER_MATERIAL",
            "input_file_name": "DIM_MAS_CUSTOMER_MATERIAL_TYPE.csv",
            "input_sheet_index": "DIM_MAS_CUSTOMER_MATERIAL_TYPE",
            "input_skip_first_row": true,
            "output_table_name": "DIM_MAS_CUSTOMER_MATERIAL_TYPE"
        }
    ]',
    config_dict | tojson
) }}
