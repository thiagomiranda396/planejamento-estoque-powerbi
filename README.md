# Planejamento de estoque com Power BI

## Problema
Um analista de compras de uma loja de varejo precisa saber quais
produtos vão faltar e quais estão sobrando no estoque. Este projeto
usa uma base pública de vendas e estoque para apoiar essa decisão.

## Perguntas que o projeto responde
- Quais produtos correm risco de faltar?
- Quais produtos têm estoque em excesso?
- Quanto repor de cada produto?
- Quanto dinheiro está parado em estoque em excesso?

## Definições
- Risco de faltar: o estoque acaba antes de o novo pedido chegar
  (cobertura em dias menor que o prazo de entrega).
- Excesso: estoque suficiente para mais de 90 dias de venda.

## Premissas
- Prazo de entrega: valor único de [a definir] dias para todos os
  produtos. Valor assumido, caso a base não informe esse dado.
- Estoque de segurança: valor fixo de [a definir] dias de venda.
- Demanda média: média simples de vendas no período analisado.
- Custo do produto: [a definir conforme a base].
- Período analisado: [a definir conforme a base].

## Fora do escopo
- Previsão de demanda.
- Sazonalidade e promoções.
- Regras de fornecedor (lote mínimo, pedido mínimo).

## Base de dados
[A definir na etapa 2: nome, link, licença, período e colunas.]
