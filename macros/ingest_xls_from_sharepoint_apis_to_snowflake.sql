{% macro ingest_xls_from_sharepoint_apis_to_snowflake() %}

    {% set XLS_INGESTION_FROM_SHAREPOINT__SNOWFLAKE_SECRET_FQDN = env_var('DBT_INPUT__XLS_INGESTION_FROM_SHAREPOINT__SNOWFLAKE_SECRET_FQDN') %}
    {% set XLS_INGESTION_FROM_SHAREPOINT__SNOWFLAKE_EXTERNAL_INTEGRATION = env_var('DBT_INPUT__XLS_INGESTION_FROM_SHAREPOINT__SNOWFLAKE_EXTERNAL_INTEGRATION') %}

    {% if XLS_INGESTION_FROM_SHAREPOINT__SNOWFLAKE_SECRET_FQDN == none %}
        {{ raise_compiler_error('Error: Environment variable DBT_INPUT__XLS_INGESTION_FROM_SHAREPOINT__SNOWFLAKE_SECRET_FQDN is not set!') }}
    {% endif %}

    {% if XLS_INGESTION_FROM_SHAREPOINT__SNOWFLAKE_EXTERNAL_INTEGRATION == none %}
        {{ raise_compiler_error('Error: Environment variable DBT_INPUT__XLS_INGESTION_FROM_SHAREPOINT__SNOWFLAKE_EXTERNAL_INTEGRATION is not set!') }}
    {% endif %}

    {% do log('Using External Access Integration: ' ~ XLS_INGESTION_FROM_SHAREPOINT__SNOWFLAKE_EXTERNAL_INTEGRATION, info=True) %}
    {% do log('Sharepoint Secret: ' ~ XLS_INGESTION_FROM_SHAREPOINT__SNOWFLAKE_SECRET_FQDN, info=True) %}

{% set sql %}
 
WITH ANONYMOUS_SHAREPOINT_XLS_INGESTION_PROCEDURE AS PROCEDURE (ETL_FILE_LIST variant, ETL_METADATA_CONTEXT variant)
    RETURNS VARIANT
    LANGUAGE PYTHON
    RUNTIME_VERSION = 3.8
    HANDLER = 'lambda_handler'
    EXTERNAL_ACCESS_INTEGRATIONS = ({{XLS_INGESTION_FROM_SHAREPOINT__SNOWFLAKE_EXTERNAL_INTEGRATION}})
    PACKAGES = ('urllib3', 'snowflake', 'snowflake-snowpark-python', 'pandas', 'openpyxl')
    SECRETS = ('cred' = {{XLS_INGESTION_FROM_SHAREPOINT__SNOWFLAKE_SECRET_FQDN}})

AS 
$$
import json
import _snowflake
import urllib3
import snowflake.snowpark as snowpark
import os
import logging
import os
from urllib3.exceptions import HTTPError
from urllib.parse import urlencode
import re
import io
import pandas as pd


# Init Logging
logger = logging.getLogger()
logger.setLevel(logging.DEBUG)

# Pool manager
http_poolm = urllib3.PoolManager()

def get_snowflake_azure_secret() -> dict:
    sharepoint_secrets = _snowflake.get_generic_secret_string('cred')
    return json.loads(sharepoint_secrets)

def get_api_token(tenant_id: str, client_id: str, secret_value: str) -> str:
    """
    Get GraphAPI Bearer Token to be used on future requests
    
    :param tenant_id: TenantID where Sharepoint is connected
    :type tenant_id: str

    :param client_id: ApplicationID from Microsoft Entra Admin
    :type client_id: str

    :param secret_value: Value from Application Secret created for the applicationID above
    :type secret_value: str

    :return: str
    """

    url = f"https://login.microsoftonline.com/{tenant_id}/oauth2/v2.0/token"

    payload = {
        'grant_type': 'client_credentials',
        'client_id': client_id,
        'client_secret': secret_value,
        'scope': 'https://graph.microsoft.com/.default'
    }

    # Encode the Request payload
    encoded_payload = urlencode(payload)

    # Define Request Headers
    headers = {
        'Cookie': '',
        'Content-Type': 'application/x-www-form-urlencoded'
    }

    # Make the Authentication POST request
    response = http_poolm.request(
        'POST',
        url,
        body=encoded_payload,
        headers=headers
    )

    decoded_response = response.data.decode('utf-8')

    if 'error' in decoded_response:
        raise Exception(f"Source Authentication Error ==> {decoded_response}")
    else:
        token = json.loads(decoded_response).get('access_token')

        if token is None:
            raise Exception(f"Missing Authentication Token on response ==> {decoded_response}")
        else:
            logger.debug("Bearer Token has been received")
            return token

def get_drive_id_by_drive_name(drive_name: str, site_id: str, api_token: str) -> str:
    """
    Fetch Sharepoint DriveID

    :param site_id: Sharepoint SiteID
    :type site_id: str

    :param drive_name: Name of the drive to be fetched (e.g.: "Documents")
    :type drive_name: str

    :param api_token: Bearer Token
    :type api_token: str

    :return: str
    """

    url = f"https://graph.microsoft.com/v1.0/sites/{site_id}/drives?select=id,name"

    headers = {
        'Authorization': api_token
    }

    try:
        response = http_poolm.request('GET', url, headers=headers)
        query_response = json.loads(response.data.decode('utf-8'))

        if len(query_response.get('value')) == 0:
            # Query returned empty - No sites found
            return None
        else:
            for drive in query_response.get('value'):
                if drive['name'] == drive_name:
                    return drive['id']

    except Exception as e:
            print(f"An error occurred: {e}")

def get_item_id_by_item_path_name(site_id: str, drive_id: str, item_path: str, item_name: str, api_token: str) -> str:
    """
    Fetch Sharepoint FileID

    :param site_id: Sharepoint SiteID
    :type site_id: str

    :param drive_id: Sharepoint DriveID where the file lives
    :type drive_id: str

    :param item_path: Path from the file (folder path)
    :type item_path: str

    :param item_name: Name from the file + extension (e.g.: myfile.txt)
    :type item_name: str

    :param api_token: Bearer Token
    :type api_token: str

    :return: str
    """

    clean_item_name = item_name.rstrip('/\\').lstrip('/\\')

    if item_path is not None and item_path != '':
        clean_path_list = item_path.replace('root','').rstrip('/\\').lstrip('/\\').split('/')
        clean_location = "/" + "/".join(clean_path_list)
        url = f"https://graph.microsoft.com/v1.0/sites/{site_id}/drives/{drive_id}/root:{clean_location}:/children"
    else:
         url = f"https://graph.microsoft.com/v1.0/sites/{site_id}/drives/{drive_id}/root/children"

    headers = {
        'Authorization': api_token
    }

    try:
        response = http_poolm.request('GET', url, headers=headers)
        query_response = json.loads(response.data.decode('utf-8'))

        if len(query_response.get('value')) == 0:
            # Query returned empty - No sites found
            return None
        else:
            for item in query_response.get('value'):
                if item['name'] == clean_item_name:
                    return item['id']

    except Exception as e:
            logger.error(f"An error occurred: {e}")
            return None

def get_file_content_from_api(api_token: str, site_id: str, drive_id: str, item_id: str) -> str:
    """
    Fetch file content from API

    :param api_token: Bearer Token
    :type api_token: str

    :param site_id: Sharepoint SiteID
    :type api_token: str

    :param drive_id: Sharepoint DriveID
    :type drive_id: str

    :param item_id: Sharepoint ItemID (id from file)
    :type item_id: str

    :return: str
    """
    # Set up headers
    headers = {
        'Authorization': f'Bearer {api_token}',
        'Accept': 'application/json'
    }

    try:
        # Construct the URL
        url = f"https://graph.microsoft.com/v1.0/sites/{site_id}/drives/{drive_id}/items/{item_id}/content"

        # Make the GET request
        response = http_poolm.request('GET', url, headers=headers)

        # Check the response status and handle the content
        if response.status == 200:
            logger.debug("Request successful")
        else:
            logger.error(f"Request failed with status code: {response.status}")
            logger.error(response.data.decode('utf-8'))  # Print the error message

        return response.data

    except HTTPError as e:
        logger.error(f"An error occurred: {e}")

def manage_output_table_name(input_filename: str) -> str:
    """
    Manage, clean and Adjust output table name

    :param input_filename: Filename to be cleansed
    :type input_filename: str

    :return: str
    """
    text = input_filename.lower()

    if text.count('.') > 1:
        parts = text.split('.')
        text = '_'.join(parts[:-1]) + '.' + parts[-1]

    text = re.sub(r'[\s\t_]+', '_', text)
    text = re.sub(r'[^a-z0-9.-]', '_', text)
    text = re.sub(r'-+', '_', text)
    text = re.sub(r'_{2,}', '_', text)
    text = text.strip('_')

    if '.' in text:
        name, ext = text.rsplit('.', 1)
        name = name.rstrip('_') 
        text = f"{name}"

    return text.upper()

def validate_metadata_context_inputs(data: dict) -> bool:
    """
    Validate metadata inputs received

    :param data: Dict Object with keys target_database(str) and target_schema(str)
    :type data: dict

    :return: bool
    """
    required_keys = ['target_database', 'target_schema']

    # Check if all required keys are present
    if all(key in data for key in required_keys):
        # Check if the values for these keys are strings
        if all(isinstance(data[key], str) for key in required_keys):
            return True
    return False

def validate_input_file_list(event: dict) -> bool:
    """
    Validates Input File List (files to be considered during the ETL)

    :return bool: Validation Result
    """
    mandatory_keys = ['input_site_id','input_drive_name','input_file_name', 'input_sheet_index', 'input_skip_first_row']

    if len(event) == 0:
        return False

    for i, obj in enumerate(event):
        if not all(key in obj for key in mandatory_keys):
            return False
    return True

def lambda_handler(session: snowpark.Session, ETL_FILE_LIST: dict, ETL_METADATA_CONTEXT: dict):
    try:
        output_results_list = []
        input_meta = json.loads(ETL_METADATA_CONTEXT)

        metadata_inputs_result = validate_metadata_context_inputs(input_meta)
        if metadata_inputs_result is False:
            raise Exception(f"Invalid metadata parameters provied over ETL_METADATA_CONTEXT - Missing Keys")

        input_file_list = json.loads(ETL_FILE_LIST)
        input_validation_result = validate_input_file_list(input_file_list)

        # Raise Error if input objects are not consistent
        if input_validation_result is False:
            raise Exception("Inputs are not consistent! Missing mandatory keys for file list")
        else:
            logger.warning("All the objects have the required parameters")

        azure_secret_object = get_snowflake_azure_secret()

        api_auth_token = get_api_token(
            tenant_id = azure_secret_object.get('MS_TENANT_ID'),
            client_id = azure_secret_object.get('MS_CLIENT_ID'),
            secret_value = azure_secret_object.get('MS_SECRET_VALUE'),
        )

        if api_auth_token is None:
            raise Exception("Error on fetching Bearer Token - Empty Value received")
        else:
            logger.warning("Bearer Token has been generated without errors")

        output_db = input_meta.get('target_database')
        output_schema = input_meta.get('target_schema')
        output_scope = f"{output_db}.{output_schema}"

        for input_etl_object in input_file_list:
            output_from_file_fetching = {}
            output_from_file_fetching.update(input_etl_object)

            sharepoint_drive_id = get_drive_id_by_drive_name(
                drive_name=input_etl_object['input_drive_name'],
                site_id=input_etl_object['input_site_id'],
                api_token= api_auth_token
            )

            if sharepoint_drive_id is None:
                output_from_file_fetching['output_error'] = "Sharepoint driveID not found - Check inputs input_site_id & input_drive_name"
                output_from_file_fetching['output_status'] = "ERROR"
                output_results_list.append(output_from_file_fetching)
                continue
            else:
                output_from_file_fetching['output_drive_id_fetched'] = sharepoint_drive_id

            sharepoint_file_id = get_item_id_by_item_path_name(
                site_id=input_etl_object['input_site_id'],
                drive_id=sharepoint_drive_id,
                item_path=input_etl_object['input_file_path'],
                item_name=input_etl_object['input_file_name'],
                api_token=api_auth_token
            )

            if sharepoint_file_id is None:
                output_from_file_fetching['output_error'] = "Sharepoint fileID not found - Check inputs input_file_path, input_file_name, input_drive_name, and input_site_id"
                output_from_file_fetching['output_status'] = "ERROR"
                output_results_list.append(output_from_file_fetching)
                continue
            else:
                output_from_file_fetching['output_file_id_fetched'] = sharepoint_file_id

            file_content = get_file_content_from_api(
                api_token= api_auth_token,
                site_id=input_etl_object['input_site_id'],
                drive_id=sharepoint_drive_id,
                item_id=sharepoint_file_id
            )

            snowdf = None

            if file_content is not None:
                if input_etl_object['input_file_name'].endswith(".xlsx"):
                    xls_data = io.BytesIO(file_content)

                    if input_etl_object['input_skip_first_row'] is True:
                        df_from_xls = pd.read_excel(xls_data, dtype=str, sheet_name=input_etl_object['input_sheet_index'], skiprows=1,na_filter=False)
                    else:
                        df_from_xls = pd.read_excel(xls_data, dtype=str, sheet_name=input_etl_object['input_sheet_index'], na_filter=False)

                    # Create Snowpark Dataframe from Pandas DF
                    snowdf = session.create_dataframe(df_from_xls)

                elif input_etl_object['input_file_name'].endswith(".csv"):
                    csv_data = io.BytesIO(file_content)
                    df_from_csv = pd.read_csv(csv_data, dtype={'col1': str, 'col2': str,'col3': str,'col4': str,'col5': str,'col6': str,'col7': str,'col8': str})
                    snowdf = session.create_dataframe(df_from_csv)
            else:
                output_from_file_fetching['output_error'] = "Empty file content has been received from Microsoft API - Check the file content"
                output_from_file_fetching['output_status'] = "ERROR"
                logger.warning(f"INPUT {str(input_etl_object)} WILL NOT be uploaded to Snowflake! Check the consistency of the file and fields! DriveID: {sharepoint_drive_id} | ItemID: {sharepoint_file_id}")
                output_results_list.append(output_from_file_fetching)
                continue

            if snowdf is not None:
                # Manage outputtable name
                if input_etl_object.get('output_table_name') is None:
                    input_name = manage_output_table_name(input_etl_object['input_file_name'])
                    snowdf.write.save_as_table(f"{output_scope}.{input_name}", mode='overwrite')
                else:
                    input_name = input_etl_object.get('output_table_name').upper()
                    snowdf.write.save_as_table(f"{output_scope}.{input_name}", mode='overwrite')

                output_from_file_fetching['output_target_table_created'] = f"{output_scope}.{input_name}"
                output_from_file_fetching['output_status'] = "SUCCESS"
                output_results_list.append(output_from_file_fetching)
                logger.warning(f"INPUT {str(input_etl_object)} was uploaded to Snowflake!")

        return output_results_list

    except Exception as e:
        logger.exception(f"An error occurred: {e}")
        raise Exception(f"An error occurred: {e}")
$$

CALL ANONYMOUS_SHAREPOINT_XLS_INGESTION_PROCEDURE(
    '[ 
        { 
            "input_site_id": "wmgmt.sharepoint.com,3c585bf6-6acf-47aa-a773-ba16f8d4e9d4,1c29fa79-c222-4354-a9de-bbbfdc2e3055",
            "input_drive_name": "Documents",
            "input_file_path": "DUPLICATE_CUSTOMER",
            "input_file_name": "Duplicate_Customer_List.csv",
            "input_sheet_index": "Duplicate_Customer_List",
            "input_skip_first_row": true,
            "output_table_name": "CREATE_MAINTAIN_EXCEPTION_DATA_LATEST"
        }
    ]'::variant,
    '{
        "target_database": "DEV_RESICONTRACT",
        "target_schema": "STG"
    }'::variant
);

{% endset %}

{% set result = run_query(sql) %}
{{ log(result, info=True) }}

{% endmacro %}