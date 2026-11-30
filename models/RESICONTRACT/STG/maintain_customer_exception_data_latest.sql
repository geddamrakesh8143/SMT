{{ config(materialized="ephemeral") }}


{{ ingest_csv_file_sharepoint_to_snf(
    '[
        {
            "input_site_id": "wmgmt.sharepoint.com,3c585bf6-6acf-47aa-a773-ba16f8d4e9d4,1c29fa79-c222-4354-a9de-bbbfdc2e3055",
            "input_drive_name": "Documents",
            "input_file_path": "MAINTAIN_CUSTOMER_EXCEPTION",
            "input_file_name": "Maintain_Customer_Exception_List.csv",
            "input_sheet_index": "Maintain_Customer_Exception_List",
            "input_skip_first_row": true,
            "output_table_name": "MAINTAIN_CUSTOMER_EXCEPTION_DATA_LATEST"
        }
    ]',
    '{
        "target_database": "DEV_RESICONTRACT",
        "target_schema": "STG"
    }'
) }}
