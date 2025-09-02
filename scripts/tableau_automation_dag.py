from datetime import datetime, timedelta
from airflow import DAG
from airflow.operators.python_operator import PythonOperator
from airflow.providers.snowflake.operators.snowflake import SnowflakeOperator

default_args = {
    'owner': 'merchant_growth',
    'depends_on_past': False,
    'start_date': datetime(2025, 1, 1),
    'email_on_failure': False,
    'email_on_retry': False,
    'retries': 1,
    'retry_delay': timedelta(minutes=5),
}

dag = DAG(
    'tableau_data_refresh',
    default_args=default_args,
    description='Automated Tableau data source refresh',
    schedule_interval='*/15 * * * *',  # Every 15 minutes
    catchup=False,
    tags=['tableau', 'automation', 'merchant_growth'],
)

# Task 1: Refresh analytics views
refresh_analytics_views = SnowflakeOperator(
    task_id='refresh_analytics_views',
    snowflake_conn_id='snowflake',
    sql="""
    -- Refresh all analytics views
    CALL merchant_growth.analytics.refresh_all_views();
    """,
    dag=dag,
)

# Task 2: Update BI tables
update_bi_tables = SnowflakeOperator(
    task_id='update_bi_tables',
    snowflake_conn_id='snowflake',
    sql="""
    -- Update analytics_out tables for Tableau
    CALL merchant_growth.analytics_out.refresh_bi_tables();
    """,
    dag=dag,
)

# Task 3: Trigger Tableau refresh
trigger_tableau_refresh = PythonOperator(
    task_id='trigger_tableau_refresh',
    python_callable=lambda: print("Triggering Tableau refresh"),
    dag=dag,
)

# Task dependencies
refresh_analytics_views >> update_bi_tables >> trigger_tableau_refresh
