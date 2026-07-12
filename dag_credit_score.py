from datetime import datetime, timedelta
from airflow import DAG
from airflow.providers.standard.operators.python import PythonOperator


# 1. Configurações básicas do agendador local
default_args = {
    'owner': 'Data Girls Finance',
    'depends_on_past': False,
    'start_date': datetime(2026, 7, 1),
    'retries': 1,
    'retry_delay': timedelta(minutes=5),
}

# 2. Funções locais (Simulando as 3 Tasks exigidas na página 2 do PDF)
def extrair_dados_api():
    print("Task 1/3: Coletando dados brutos do dataset Credit Score...")
    # Aqui entraria o comando local para ler o seu CSV bruto
    return "Dados extraídos com sucesso para a Camada Bronze!"

def processar_camada_prata():
    print("Task 2/3: Executando regras de limpeza e qualidade na Camada Prata...")
    print("Tratando idades negativas, nulos e padronizando nomes/profissões...")
    return "Camada Prata processada com sucesso!"

def carregar_camada_ouro():
    print("Task 3/3: Carregando dados no Modelo Dimensional (Star Schema) na Ouro...")
    print("Criando Tabelas Fato, Dimensões e aplicando normalização de empréstimos...")
    return "Camada Ouro carregada com sucesso localmente!"

# 3. Definição da DAG
with DAG(
    'pipeline_etl_local_credit_score',
    default_args=default_args,
    description='Pipeline ETL Local - Projeto Final Data Girls',
    schedule='@daily', # Agendamento diário exigido pelo projeto
    catchup=False,
) as dag:

    # Mapeando as 3 Tasks idênticas às solicitadas na DICA da página 2 do manual:
    task_extrair = PythonOperator(
        task_id='extrair_dados_api_ou_csv',
        python_callable=extrair_dados_api,
    )

    task_prata = PythonOperator(
        task_id='processamento_camada_prata',
        python_callable=processar_camada_prata,
    )

    task_ouro = PythonOperator(
        task_id='upload_e_carga_camada_ouro',
        python_callable=carregar_camada_ouro,
    )

    # Fluxo de execução local das tarefas: uma atrás da outra
    task_extrair >> task_prata >> task_ouro
    
    # Bloco de teste: se executado direto pelo terminal, força as funções a rodarem na ordem
if __name__ == "__main__":
    print("\n--- INICIANDO SIMULAÇÃO DO PIPELINE AIRFLOW ---")
    extrair_dados_api()
    processar_camada_prata()
    carregar_camada_ouro()
    print("--- PIPELINE CONCLUÍDO COM SUCESSO ---\n")
