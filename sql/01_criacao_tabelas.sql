CREATE TABLE stg_vendas (
  data TEXT, marca TEXT, produto_id TEXT, produto_nome TEXT,
  unidades TEXT, preco_unit TEXT, receita TEXT,
  tipo_transacao TEXT, nivel_preco TEXT
);

CREATE TABLE stg_estoque (
  produto_id TEXT, marca TEXT, produto_nome TEXT,
  qtd_estoque TEXT, custo_unit TEXT, data_ult_reposicao TEXT
);

CREATE TABLE stg_fornecedor (
  marca TEXT, fornecedor_id TEXT, fornecedor_nome TEXT,
  lead_time_medio TEXT, lead_time_desvio TEXT,
  lead_time_min TEXT, lead_time_max TEXT
);

CREATE TABLE vendas AS
SELECT
  data::date                                   AS data,          -- já vem AAAA-MM-DD
  TRIM(marca)                                  AS marca,
  TRIM(produto_id)                             AS produto_id,
  TRIM(produto_nome)                           AS produto_nome,
  REPLACE(unidades,  ',', '')::numeric::int    AS unidades,      -- devolução fica negativa
  REPLACE(preco_unit,',', '')::numeric(12,2)   AS preco_unit,
  REPLACE(receita,   ',', '')::numeric(14,2)   AS receita,
  TRIM(tipo_transacao)                         AS tipo_transacao,
  TRIM(nivel_preco)                            AS nivel_preco
FROM stg_vendas;

CREATE TABLE estoque AS
SELECT
  TRIM(produto_id)                                         AS produto_id,
  TRIM(marca)                                              AS marca,
  TRIM(produto_nome)                                       AS produto_nome,
  qtd_estoque::int                                         AS qtd_estoque,
  REPLACE(NULLIF(TRIM(custo_unit), '#N/A'), ',', '')::numeric(12,2) AS custo_unit,
  TO_DATE(data_ult_reposicao, 'MM/DD/YYYY')                AS data_ult_reposicao
FROM stg_estoque;

CREATE TABLE fornecedor AS
SELECT
  TRIM(marca) AS marca, TRIM(fornecedor_id) AS fornecedor_id, TRIM(fornecedor_nome) AS fornecedor_nome,
  lead_time_medio::numeric  AS lead_time_medio,
  lead_time_desvio::numeric AS lead_time_desvio,
  lead_time_min::numeric    AS lead_time_min,
  lead_time_max::numeric    AS lead_time_max
FROM stg_fornecedor;