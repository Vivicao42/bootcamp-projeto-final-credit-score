CREATE OR REPLACE TABLE `projeto-final-501002.camada_ouro.dim_cliente` AS
WITH clientes_unificados AS (
  SELECT Id_Cliente, Mes, Nome_Cliente, Documento_Identificacao, Profissao FROM `projeto-final-501002.camada_prata.credit_score_train_limpo`
  UNION DISTINCT
  SELECT Id_Cliente, Mes, Nome_Cliente, Documento_Identificacao, Profissao FROM `projeto-final-501002.camada_prata.credit_score_test_limpo`
)
SELECT 
  Id_Cliente,
  Nome_Cliente,
  Documento_Identificacao,
  CASE WHEN Profissao IS NULL OR Profissao = '' THEN 'Não Informado' ELSE Profissao END AS Profissao
FROM clientes_unificados
QUALIFY ROW_NUMBER() OVER(PARTITION BY Id_Cliente ORDER BY Mes DESC) = 1;

CREATE OR REPLACE TABLE `projeto-final-501002.camada_ouro.dim_perfil` AS
WITH perfis_unificados AS (
  SELECT Classificacao_Mix_Credito, Comportamento_Pagamento FROM `projeto-final-501002.camada_prata.credit_score_train_limpo`
  UNION DISTINCT
  SELECT Classificacao_Mix_Credito, Comportamento_Pagamento FROM `projeto-final-501002.camada_prata.credit_score_test_limpo`
)
SELECT DISTINCT
  FARM_FINGERPRINT(CONCAT(COALESCE(Classificacao_Mix_Credito, 'Não Informado'), '_', COALESCE(Comportamento_Pagamento, 'Não Informado'))) AS Id_Perfil,
  Classificacao_Mix_Credito,
  Comportamento_Pagamento
FROM perfis_unificados;


CREATE OR REPLACE TABLE `projeto-final-501002.camada_ouro.dim_emprestimos_cliente` AS
WITH emprestimos_brutos AS (
  SELECT Id_Cliente, Tipos_De_Emprestimo FROM `projeto-final-501002.camada_prata.credit_score_train_limpo`
  UNION DISTINCT
  SELECT Id_Cliente, Tipos_De_Emprestimo FROM `projeto-final-501002.camada_prata.credit_score_test_limpo`
),
emprestimos_divididos AS (
  SELECT 
    Id_Cliente,
    TRIM(REPLACE(tipo_individual, 'and ', '')) AS tipo_emprestimo_limpo
  FROM emprestimos_brutos,
  UNNEST(SPLIT(Tipos_De_Emprestimo, ',')) AS tipo_individual
  WHERE Tipos_De_Emprestimo IS NOT NULL AND Tipos_De_Emprestimo != 'No Loan' AND Tipos_De_Emprestimo != ''
)
SELECT DISTINCT
  Id_Cliente,
  CASE 
    WHEN tipo_emprestimo_limpo = 'Auto Loan' THEN 'Empréstimo Automotivo'
    WHEN tipo_emprestimo_limpo = 'Home Equity Loan' THEN 'Empréstimo de Garantia de Imóvel'
    WHEN tipo_emprestimo_limpo = 'Credit Card Loan' THEN 'Empréstimo de Cartão de Crédito'
    WHEN tipo_emprestimo_limpo = 'Personal Loan' THEN 'Empréstimo Pessoal'
    WHEN tipo_emprestimo_limpo = 'Debt Consolidation Loan' THEN 'Consolidação de Dívidas'
    WHEN tipo_emprestimo_limpo = 'Mortgage' THEN 'Hipoteca'
    WHEN tipo_emprestimo_limpo = 'Student Loan' THEN 'Empréstimo Estudantil'
    WHEN tipo_emprestimo_limpo = 'Payday Loan' THEN 'Empréstimo de Dia de Pagamento (Antecipação)'
    ELSE tipo_emprestimo_limpo
  END AS Tipo_Emprestimo
FROM emprestimos_divididos
WHERE tipo_emprestimo_limpo != '' AND tipo_emprestimo_limpo IS NOT NULL;


CREATE OR REPLACE TABLE `projeto-final-501002.camada_ouro.fato_credito` AS
WITH dados_combinados AS (
  -- 1. Puxa todos os dados de Treino
  SELECT 
    Id_Cliente, Mes, Idade, Tempo_Historico_Credito, Renda_Anual, Salario_Liquido_Mensal,
    Qtd_Contas_Bancarias, Qtd_Cartoes_Credito, Taxa_Juros_Cobrada, Qtd_Emprestimos_Ativos,
    Dias_Atraso_Vencimento, Qtd_Pagamentos_Atrasados, Percentual_Alteracao_Limite,
    Qtd_Consultas_Credito, Divida_Total_Restante, Taxa_Utilizacao_Credito,
    Parcela_Mensal_Emprestimos, Valor_Investido_Mensal, Saldo_Restante_Mensal,
    Pagou_Minimo_Cartao, Classificacao_Mix_Credito, Comportamento_Pagamento,
    Score_Credito, 
    'Treino' AS Tipo_Registro 
  FROM `projeto-final-501002.camada_prata.credit_score_train_limpo`
  
  UNION ALL
  
  -- 2. Puxa todos os dados de Teste (alinhando as posições e injetando NULL no Score)
  SELECT 
    Id_Cliente, Mes, Idade, Tempo_Historico_Credito, Renda_Anual, Salario_Liquido_Mensal,
    Qtd_Contas_Bancarias, Qtd_Cartoes_Credito, Taxa_Juros_Cobrada, Qtd_Emprestimos_Ativos,
    Dias_Atraso_Vencimento, Qtd_Pagamentos_Atrasados, Percentual_Alteracao_Limite,
    Qtd_Consultas_Credito, Divida_Total_Restante, Taxa_Utilizacao_Credito,
    Parcela_Mensal_Emprestimos, Valor_Investido_Mensal, Saldo_Restante_Mensal,
    Pagou_Minimo_Cartao, Classificacao_Mix_Credito, Comportamento_Pagamento,
    CAST(NULL AS STRING) AS Score_Credito, 
    'Teste' AS Tipo_Registro 
  FROM `projeto-final-501002.camada_prata.credit_score_test_limpo`
)

SELECT 
  Id_Cliente,
  FARM_FINGERPRINT(CONCAT(COALESCE(Classificacao_Mix_Credito, 'Não Informado'), '_', COALESCE(Comportamento_Pagamento, 'Não Informado'))) AS Id_Perfil,
  Mes,
  Tipo_Registro,
  Idade,
  Tempo_Historico_Credito,
  Renda_Anual,
  Salario_Liquido_Mensal,
  Qtd_Contas_Bancarias,
  Qtd_Cartoes_Credito,
  Taxa_Juros_Cobrada,
  Qtd_Emprestimos_Ativos,
  Dias_Atraso_Vencimento,
  Qtd_Pagamentos_Atrasados,
  Percentual_Alteracao_Limite,
  Qtd_Consultas_Credito,
  Divida_Total_Restante,
  Taxa_Utilizacao_Credito,
  Parcela_Mensal_Emprestimos,
  Valor_Investido_Mensal,
  Saldo_Restante_Mensal,
  Pagou_Minimo_Cartao, -- Adicionado perfeitamente na granularidade da Fato
  Score_Credito
FROM dados_combinados;
