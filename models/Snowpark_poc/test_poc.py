import snowflake.snowpark.functions as F

def model(dbt, session):
    dbt.config(materialized = "table",packages = ["pandas"])
    df = dbt.source("resiaddress_ods", "customer")
    df = df.filter(col("route_execution_date") == '2024-01-31')

    return df