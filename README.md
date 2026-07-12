# 📊 Projeto Final: Pipeline de ETL e Modelagem Dimensional para Score de Crédito
**Fintech fictícia:** Data Girls Finance  
**Tecnologias Utilizadas:** Google BigQuery (SQL Avançado), Apache Airflow (Python), Docker, Git

---

## 📌 1. Escopo e Arquitetura do Projeto
Este projeto implementou um pipeline de Engenharia de Dados completo seguindo a Arquitetura Medalhão para estruturar, higienizar e modelar a base de dados histórica de concessão de crédito da fintech. O ecossistema foi estruturado em três camadas físicas dentro do Data Warehouse (BigQuery):

- **Camada Bronze:** Hospedagem dos dados brutos e desnormalizados vindos das origens (Tabelas externas via CSV de Treino e Teste).
- **Camada Prata:** Camada de higienização, tipagem estrita, saneamento de nulos e aplicação de regras de validação de qualidade de dados.
- **Camada Ouro:** Modelo dimensional final (**Star Schema**) otimizado para consultas analíticas e consumo de dashboards de BI.

---

## 📌 2. Respostas às Perguntas Norteadoras de Negócio

### 1. Como garantir que os dados cadastrais e financeiros dos clientes estejam sempre atualizados e prontos para utilização pelas equipes de negócio?
**Resposta:** O pipeline foi estruturado de forma incremental e automatizada utilizando o Apache Airflow com agendamento diário (`@daily`). Isso garante que novas cargas de movimentações financeiras sejam processadas, higienizadas e disponibilizadas nas tabelas analíticas da Camada Ouro a cada 24 horas, prontas para o consumo ágil das equipes de Analytics e Crédito.

### 2. Quais validações de qualidade dos dados devem ser realizadas antes que as informações sejam disponibilizadas para análises e modelos de score de crédito?
**Resposta:** Foram aplicadas rigorosas regras de Data Profiling e higienização na Camada Prata:
- **Tipagem Segura:** Uso de `SAFE_CAST` combinado com `REGEXP_REPLACE` para remover caracteres especiais parasitários (como underlines e símbolos de teclado) de campos numéricos (como `Age`, `Annual_Income` e `Monthly_Inhand_Salary`), evitando falhas catastróficas de execução no pipeline.
- **Tratamento de Outliers e Anomalias:** Valores impossíveis para o negócio, como idades negativas (`-500` anos) ou rendas zeradas/negativas, foram convertidos para `NULL` para não distorcer as métricas estatísticas dos modelos de risco.
- **Auto-Correção por Histórico:** Aplicação de funções de janela analíticas (`LAST_VALUE` com `IGNORE NULLS` sobre a partição do `Customer_ID`) para preencher falhas cadastrais mensais de variáveis estáticas (como `Nome_Cliente`, `Profissao` e `Classificacao_Mix_Credito`), utilizando dados legítimos do próprio histórico do cliente baseado no seu ID repetido.

### 3. Como estruturar um pipeline que permita atualizações periódicas dos dados sem duplicar registros e preservando sua consistência?
**Resposta:** Na Camada Ouro, a tabela transacional `fato_credito` utiliza o par de chaves `Id_Cliente` + `Mes` para manter a consistência da linha do tempo. Para as tabelas de dimensão cadastral estável (como a `dim_cliente`), aplicou-se a técnica `QUALIFY ROW_NUMBER() OVER(PARTITION BY Id_Cliente ORDER BY Mes DESC) = 1`. Esta regra garante que, independentemente de quantas fotografias mensais o cliente possua no histórico, apenas o registro cadastral mais recente e atualizado seja mantido na dimensão, eliminando duplicidades físicas no modelo estrela.

### 4. Como organizar e armazenar os dados para facilitar consultas analíticas e alimentar dashboards ou modelos preditivos de classificação de crédito?
**Resposta:** O tabelão bruto desnormalizado original foi quebrado no modelo dimensional **Star Schema** na Camada Ouro, composto por uma tabela de fatos central (`fato_credito`) e tabelas de dimensões (`dim_cliente`, `dim_perfil` e `dim_emprestimos_cliente`). Adicionalmente, realizou-se a normalização avançada da coluna multivalorada de empréstimos através da técnica de `UNNEST(SPLIT())`. Esta arquitetura substitui textos longos por chaves numéricas leves de hash (`FARM_FINGERPRINT`), otimizando o tempo de execução de cruzamentos (*joins*) e o consumo de memória em ferramentas de visualização como o Power BI.

---

## 🚀 Como Executar o Projeto Localmente

Como o pipeline foi modularizado e containerizado, você pode testar a automação e as transformações diretamente na sua máquina seguindo os passos abaixo:

### 1. Pré-requisitos
Certifique-se de ter instalado em sua máquina:
- **Python 3.10 ou superior**
- **Docker e Docker Compose**

### 2. Clonar o Repositório
Abra o seu terminal e execute o comando para baixar o projeto:
```bash
git clone https://github.com
cd NOME-DO-REPOSITORIO
```

### 3. Execução e Simulação da DAG do Airflow (Via CLI)
Para validar a ordem de precedência cronológica e a integridade das 3 tasks obrigatórias (`extrair >> prata >> ouro`) sem a necessidade de subir o servidor completo do Airflow, execute o script diretamente via linha de comando:
```bash
python dags/dag_credit_score.py
```
*O console exibirá o log sequencial do pipeline sendo simulado e concluído com sucesso.*

### 4. Inicialização via Docker (Ambiente Isolado)
Para subir o ecossistema completo do Apache Airflow em um container isolado, execute o comando de build na raiz do projeto:
```bash
docker build -t airflow-data-girls .
```



## 📌 3. Orquestração e Infraestrutura (Airflow & Docker)
- **Automação:** O arquivo `dag_credit_score.py` gerencia o fluxo de dependências das tarefas, mapeando as 3 tasks obrigatórias exigidas no manual (Extração ➔ Processamento Prata/Prata ➔ Carga Ouro/Ouro). Para validação em ambiente local, os acionamentos foram testados com sucesso via CLI.
- **Containerização:** O ambiente de microsserviço foi documentado via `Dockerfile` apontando para a imagem oficial estável do Airflow (`apache/airflow:2.7.1-python3.10`), garantindo a reprodutibilidade idêntica do pipeline em qualquer máquina de produção.
