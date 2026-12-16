CREATE VIEW dim_produto AS
SELECT DISTINCT ON (p.produto_id)
       p.produto_id, p.produto_nome, p.marca, f.fornecedor_id
FROM (
  SELECT produto_id, produto_nome, marca, 1 AS prioridade FROM estoque
  UNION ALL
  SELECT produto_id, produto_nome, marca, 2 FROM vendas
) p
LEFT JOIN fornecedor f ON f.marca = p.marca
ORDER BY p.produto_id, p.prioridade;

CREATE VIEW dim_fornecedor AS
SELECT fornecedor_id, fornecedor_nome, marca,
       lead_time_medio, lead_time_desvio, lead_time_min, lead_time_max
FROM fornecedor;

CREATE VIEW fato_vendas AS
SELECT data, produto_id, tipo_transacao, unidades, preco_unit, receita
FROM vendas;

CREATE VIEW fato_estoque AS
SELECT produto_id, qtd_estoque, custo_unit,
       qtd_estoque * custo_unit AS valor_estoque,   -- nulo quando custo é nulo
       data_ult_reposicao
FROM estoque;