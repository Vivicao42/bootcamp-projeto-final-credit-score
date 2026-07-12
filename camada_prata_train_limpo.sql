CREATE OR REPLACE TABLE `projeto-final-501002.camada_prata.credit_score_train_limpo` AS 

WITH dados_brutos AS (
  SELECT 
    Customer_ID, Month, Name, SSN, Occupation, Credit_Mix, Payment_Behaviour, Type_of_Loan, Credit_Score, Credit_History_Age,
    Payment_of_Min_Amount, -- [CORRIGIDO] A 27ª coluna incluída aqui na extração
    
    -- Limpezas e conversões numéricas seguras
    SAFE_CAST(REGEXP_REPLACE(Age, r'[^0-9-]', '') AS INT64) AS idade_bruta,
    SAFE_CAST(REGEXP_REPLACE(Annual_Income, r'[^0-9.-]', '') AS NUMERIC) AS renda_anual_bruta,
    SAFE_CAST(REGEXP_REPLACE(Monthly_Inhand_Salary, r'[^0-9.]', '') AS NUMERIC) AS salario_liquido_bruto,
    SAFE_CAST(REGEXP_REPLACE(Num_of_Loan, r'[^0-9-]', '') AS INT64) AS qtd_emprestimos_bruta,
    SAFE_CAST(REGEXP_REPLACE(Num_of_Delayed_Payment, r'[^0-9-]', '') AS INT64) AS qtd_atrasos_bruta,
    SAFE_CAST(REGEXP_REPLACE(Outstanding_Debt, r'[^0-9.]', '') AS NUMERIC) AS divida_total_restante_bruta,
    SAFE_CAST(REGEXP_REPLACE(Monthly_Balance, r'[^0-9.-]', '') AS NUMERIC) AS saldo_restante_mensal_bruta,
    
    -- Conversões diretas sem sujeira de texto
    SAFE_CAST(Num_Bank_Accounts AS INT64) AS qtd_contas_bancarias_bruta,
    SAFE_CAST(Num_Credit_Card AS INT64) AS Qtd_Cartoes_Credito,
    SAFE_CAST(Interest_Rate AS NUMERIC) AS Taxa_Juros_Cobrada,
    SAFE_CAST(Delay_from_due_date AS INT64) AS Dias_Atraso_Vencimento,
    SAFE_CAST(Changed_Credit_Limit AS NUMERIC) AS Percentual_Alteracao_Limite,
    SAFE_CAST(Num_Credit_Inquiries AS INT64) AS Qtd_Consultas_Credito,
    SAFE_CAST(Credit_Utilization_Ratio AS NUMERIC) AS Taxa_Utilizacao_Credito,
    SAFE_CAST(Total_EMI_per_month AS NUMERIC) AS Parcela_Mensal_Emprestimos,
    SAFE_CAST(Amount_invested_monthly AS NUMERIC) AS Valor_Investido_Mensal
  FROM `projeto-final-501002.camada_bronze.credit_score_train`
)

SELECT
  Customer_ID AS Id_Cliente,
  Month AS Mes,
  Credit_Score AS Score_Credito,
  Type_of_Loan AS Tipos_De_Emprestimo,
  Qtd_Cartoes_Credito,
  Taxa_Juros_Cobrada,
  Dias_Atraso_Vencimento,
  Percentual_Alteracao_Limite,
  Qtd_Consultas_Credito,
  Taxa_Utilizacao_Credito,
  Parcela_Mensal_Emprestimos,
  Valor_Investido_Mensal,
  
  -- ===== TRATAMENTO DE TEXTOS E CRONOLOGIA =====
  NULLIF(REGEXP_REPLACE(SSN, r'[^0-9-]', ''), '') AS Documento_Identificacao,
  NULLIF(REGEXP_REPLACE(Credit_History_Age, r'[^a-zA-Z0-9á-úÁ-ÚçÇ ]', ''), '') AS Tempo_Historico_Credito,

  -- [CORRIGIDO] Tratamento para a coluna Payment_of_Min_Amount (Substitui 'NM' ou nulos por 'Não Informado')
  CASE 
    WHEN Payment_of_Min_Amount IS NULL OR Payment_of_Min_Amount = 'NM' THEN 'Não Informado'
    ELSE Payment_of_Min_Amount
  END AS Pagou_Minimo_Cartao,

  -- ===== REGRAS DE JANELA (VARIÁVEIS ESTÁTICAS AUTO-CORRIGIDAS) =====
  LAST_VALUE(NULLIF(REGEXP_REPLACE(Name, r'[^a-zA-Zá-úÁ-ÚçÇ ]', ''), '') IGNORE NULLS) 
    OVER (PARTITION BY Customer_ID ORDER BY Month DESC ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS Nome_Cliente,

  LAST_VALUE(NULLIF(REGEXP_REPLACE(Occupation, r'[^a-zA-Zá-úÁ-ÚçÇ ]', ''), '') IGNORE NULLS) 
    OVER (PARTITION BY Customer_ID ORDER BY Month DESC ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS Profissao,

  LAST_VALUE(NULLIF(REGEXP_REPLACE(Credit_Mix, r'[^a-zA-Zá-úÁ-ÚçÇ ]', ''), '') IGNORE NULLS) 
    OVER (PARTITION BY Customer_ID ORDER BY Month DESC ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS Classificacao_Mix_Credito,

  -- ===== VARIÁVEL DINÂMICA =====
  CASE 
    WHEN Payment_Behaviour IS NULL OR REGEXP_REPLACE(Payment_Behaviour, r'[^a-zA-Z_ ]', '') = '' THEN 'Não Informado'
    ELSE REGEXP_REPLACE(Payment_Behaviour, r'[^a-zA-Z_ ]', '')
  END AS Comportamento_Pagamento,

  -- ===== VALIDAÇÕES DE REGRAS DE NEGÓCIO BANCÁRIAS =====
  CASE WHEN idade_bruta < 18 OR idade_bruta > 100 THEN NULL ELSE idade_bruta END AS Idade,
  CASE WHEN renda_anual_bruta <= 0 THEN NULL ELSE renda_anual_bruta END AS Renda_Anual,
  CASE WHEN salario_liquido_bruto <= 0 THEN NULL ELSE salario_liquido_bruto END AS Salario_Liquido_Mensal,
  CASE WHEN qtd_contas_bancarias_bruta < 0 THEN NULL ELSE qtd_contas_bancarias_bruta END AS Qtd_Contas_Bancarias,
  CASE WHEN qtd_emprestimos_bruta < 0 THEN NULL ELSE qtd_emprestimos_bruta END AS Qtd_Emprestimos_Ativos,
  CASE WHEN qtd_atrasos_bruta < 0 THEN 0 ELSE qtd_atrasos_bruta END AS Qtd_Pagamentos_Atrasados,
  
  divida_total_restante_bruta AS Divida_Total_Restante,
  saldo_restante_mensal_bruta AS Saldo_Restante_Mensal

FROM dados_brutos;
