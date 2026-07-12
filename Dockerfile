FROM apache/airflow:2.7.1-python3.10
COPY ./dags /opt/airflow/dags
RUN pip install --no-cache-dir apache-airflow-providers-google
