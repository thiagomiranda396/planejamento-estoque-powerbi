# Planejamento de estoque com Power BI

Dashboard de planejamento de estoque para uma revenda de pneus, feito com PostgreSQL, Power Query e DAX no Power BI. O projeto responde quais produtos correm risco de faltar, quais estão sobrando, quanto repor de cada um e quanto capital está parado em excesso.

![Visão geral do estoque](imagens/01-visao-geral.png)

## Dashboard interativo

👉 [Acessar o dashboard interativo no Power BI](https://app.powerbi.com/view?r=eyJrIjoiMDJmOTZkMTMtZDNiMC00NGE5LWIxM2ItNGQzMTJmMGYyZGMwIiwidCI6Ijc5ODQ4YTQzLTY3YjctNGYxNC05OWEwLWViOGRkZDkzMjFiNyJ9)

O dashboard tem três páginas (visão geral, ruptura e excesso, sugestão de reposição) e permite filtrar por:

- Classe ABC
- Fornecedor

## Problema

Um analista de compras precisa decidir o que comprar e o que segurar. Sem uma visão de cobertura e ponto de reposição, a empresa compra demais o que já sobra e deixa faltar o que vende.

Perguntas que o projeto responde:

1. Quais produtos correm risco de faltar antes de o próximo pedido chegar?
2. Quais produtos têm estoque em excesso?
3. Quanto repor de cada produto, e de qual fornecedor?
4. Quanto do valor do estoque está parado acima do necessário?

## Base de dados

- **Nome:** [Tyre Retail Sales & Inventory Dataset (2024–2026)](https://www.kaggle.com/datasets/samauto/tyre-retail-sales-and-inventory-dataset-20242026), Kaggle, autor samauto.
- **Licença:** CC0: Public Domain.
- **Origem:** derivada de registros reais de um revendedor de pneus. Marcas, fornecedores e códigos de produto foram anonimizados pelo autor.
- **Moeda:** valores em rúpia (INR), ajustados pelo autor por um fator constante. Os valores absolutos não representam preços reais, por isso as análises em valor aparecem em percentual.

| Arquivo | Conteúdo |
|---|---|
| Sales | 16.999 linhas (16.120 vendas e 879 devoluções), diárias, de 08/04/2024 a 31/03/2026 (723 dias) |
| Current Stock | 253 SKUs com quantidade em estoque, custo unitário e data da última reposição |
| Supplier | 4 fornecedores, um por marca, com lead time médio, mínimo, máximo e desvio padrão (dias) |

## Método

1. **Carga e tratamento no PostgreSQL.** Os CSVs foram carregados em tabelas de staging (texto) e convertidos para tipos corretos: datas, números sem separador de milhar e custo `#N/A` transformado em nulo. Scripts em [`sql/01_criacao_tabelas.sql`](sql/01_criacao_tabelas.sql).
2. **Modelo em estrela.** Views `dim_produto`, `dim_fornecedor`, `fato_vendas` e `fato_estoque` ([`sql/02_criacao_views.sql`](sql/02_criacao_views.sql)), importadas no Power BI e ligadas a uma tabela de datas.
3. **Validação.** Totais conferidos entre o CSV original e o Power Query: 16.120 vendas (84.848 unidades) e 879 devoluções (−3.430 unidades). Os resultados do modelo (curva ABC, itens em risco, giro, quantidade sugerida e capital parado) foram recalculados de forma independente a partir dos CSVs e bateram com o Power BI.
4. **Medidas DAX** para demanda, estoque de segurança, ponto de reposição, cobertura, giro, estoque máximo, sugestão de compra e capital parado.
5. **Dashboard** com três páginas: visão geral, ruptura e excesso, sugestão de reposição. Filtros por classe ABC e fornecedor.

## Premissas

- **Data do estoque:** a base não informa a data da foto do estoque. Assume-se que o saldo corresponde ao fim do período de vendas (31/03/2026).
- **Demanda:** só transações de venda (Sale). Devoluções ficam fora da demanda de reposição.
- **Demanda média diária:** unidades vendidas ÷ 723 dias, contando os dias sem venda.
- **Lead time:** cada produto usa o lead time médio do fornecedor da sua marca (40, 60, 50 e 60 dias para os fornecedores 1 a 4). Nenhuma marca tem mais de um fornecedor.
- **Nível de serviço:** 95% (Z = 1,65).
- **Revisão do estoque:** a cada 30 dias.
- **Produtos sem registro de estoque:** 12 produtos aparecem nas vendas mas não no estoque. Foram considerados com estoque zero e tratados como candidatos a ruptura.
- **Produtos sem custo:** P0119 e P0166 não têm custo unitário. O custo não foi estimado: ficam fora das análises em valor e entram nas análises em quantidade.
- **Linhas repetidas:** 1.819 linhas de venda são idênticas a outra. Foram mantidas, porque sem número de nota não é possível provar que são duplicatas.

## Fórmulas DAX

**Demanda e variabilidade**

```DAX
Demanda Bruta = CALCULATE( SUM( fVendas[unidades] ), fVendas[tipo_transacao] = "Sale" )

Demanda Media Diaria = DIVIDE( [Demanda Bruta], [Dias Periodo] )

-- desvio padrão amostral da demanda diária, com dias sem venda contados como zero
Desvio Demanda Diaria = STDEVX.S( VALUES( dim_data[Date] ), [Demanda Bruta] + 0 )
```

**Estoque de segurança e ponto de reposição** (calculados por produto)

ES = Z × √(LT × σd² + d² × σLT²), que considera a variação da demanda e do prazo de entrega.

```DAX
Estoque Seguranca =
SUMX(
    VALUES( dProduto[produto_id] ),
    VAR d   = [Demanda Media Diaria]
    VAR sd  = [Desvio Demanda Diaria]
    VAR lt  = CALCULATE( MAX( dProduto[LT Medio] ) )
    VAR slt = CALCULATE( MAX( dProduto[LT Desvio] ) )
    RETURN 1.65 * SQRT( lt * sd ^ 2 + d ^ 2 * slt ^ 2 )
)

Ponto Reposicao =
SUMX(
    VALUES( dProduto[produto_id] ),
    [Demanda Media Diaria] * CALCULATE( MAX( dProduto[LT Medio] ) ) + [Estoque Seguranca]
)
```

**Cobertura e giro**

```DAX
Cobertura Dias = DIVIDE( [Estoque Atual], [Demanda Media Diaria] )

-- custo das vendas: unidades vendidas x custo unitário atual (a base não tem custo histórico)
Custo Vendas =
SUMX( VALUES( dProduto[produto_id] ), [Demanda Bruta] * CALCULATE( MAX( fEstoque[custo_unit] ) ) )

Giro Periodo = DIVIDE( [Custo Vendas], SUM( fEstoque[valor_estoque] ) )
Giro Anual   = DIVIDE( [Giro Periodo] * 365, [Dias Periodo] )
```

A cobertura média do painel é calculada no total (estoque total ÷ demanda diária total), e não como média simples por item, porque itens que quase não vendem teriam coberturas de milhares de dias.

**Risco, reposição e excesso**

```DAX
Itens em Risco =
COUNTROWS(
    FILTER(
        VALUES( dProduto[produto_id] ),
        [Demanda Media Diaria] > 0
            && [Cobertura Dias] < CALCULATE( MAX( dProduto[LT Medio] ) )
    )
)

-- revisão a cada 30 dias
Estoque Maximo =
SUMX( VALUES( dProduto[produto_id] ), [Ponto Reposicao] + [Demanda Media Diaria] * 30 )

-- repor até o estoque máximo quando o estoque está no ponto de reposição ou abaixo
Qtd Sugerida =
SUMX(
    VALUES( dProduto[produto_id] ),
    VAR est = [Estoque Atual]
    RETURN
        IF(
            [Demanda Media Diaria] > 0 && est <= [Ponto Reposicao],
            ROUNDUP( [Estoque Maximo] - est, 0 )
        )
)

Capital Parado =
SUMX(
    VALUES( dProduto[produto_id] ),
    MAX( 0, [Estoque Atual] - [Estoque Maximo] ) * CALCULATE( MAX( fEstoque[custo_unit] ) )
)

Capital Parado % = DIVIDE( [Capital Parado], [Valor Estoque] )
```

**Curva ABC** (coluna calculada em `dProduto`): classificação pela receita de vendas no período. Classe A até 80% da receita acumulada, B até 95% e C o restante. Produtos sem venda ficam na classe C.

## Resultados

| Indicador | Resultado |
|---|---|
| Giro do estoque | 4,31 no período de 723 dias, equivalente a 2,17 por ano |
| Cobertura média | 156,8 dias de estoque |
| Capital parado | 50,4% do valor do estoque está acima do estoque máximo |
| Itens em risco de ruptura | 51 produtos com cobertura menor que o lead time |
| Itens no ponto de reposição ou abaixo | 79 |
| Itens em excesso | 181 |
| Quantidade sugerida de compra | 7.233 unidades |

**Curva ABC:** 50 produtos na classe A (80% da receita), 74 na classe B (15%) e 141 na classe C (5%).

**Principais achados**

- **Ruptura e excesso ao mesmo tempo.** O estoque total cobre cerca de 157 dias, mas 51 produtos vão acabar antes de o próximo pedido chegar. O problema não é falta de estoque, é estoque no produto errado.
- **O risco atinge os itens que mais vendem.** Dos 51 itens em risco, 22 são da classe A (17 B e 12 C). Isso é 44% dos 50 produtos que formam 80% da receita.
- **O capital parado cresce nas classes de menor venda.** A parcela do valor do estoque acima do máximo é 32,7% na classe A, 63,0% na B e 78,7% na C.
- **A compra se concentra em um fornecedor.** Das 7.233 unidades sugeridas, 5.561 são do Supplier 3, 927 do Supplier 1, 561 do Supplier 2 e 184 do Supplier 4.
- **Supplier 4 tem cerca de 1.035 dias de cobertura** para um lead time de 60 dias, o maior excesso relativo entre os fornecedores.

![Ruptura e excesso](imagens/02-ruptura-excesso.png)

![Sugestão de reposição](imagens/03-sugestao-reposicao.png)

## Limitações

- **Giro aproximado:** sem histórico de saldos, o estoque atual substitui o estoque médio. O custo das vendas usa o custo unitário atual, e 3.175 das 84.848 unidades vendidas (cerca de 3,7%) ficam fora por serem de produtos sem custo ou sem registro de estoque.
- **Demanda intermitente:** a fórmula do estoque de segurança supõe demanda aproximadamente normal. Com muitos dias sem venda, o resultado tende a ser conservador.
- **Sem lote mínimo, lote econômico nem pedidos em trânsito:** a base não informa esses dados, então a quantidade sugerida não os considera.
- **Sem previsão de demanda:** a reposição usa a média histórica, sem sazonalidade nem tendência.
- **Valores em moeda ajustados pelo autor da base:** por isso o capital parado aparece em percentual, e não em valor.
- **Data do estoque assumida:** se o saldo não for de 31/03/2026, cobertura e risco mudam.

## Arquivos do repositório

| Caminho | Conteúdo |
|---|---|
| [`planejamento_estoque.pbix`](planejamento_estoque.pbix) | Relatório do Power BI (abre no Power BI Desktop) |
| [`dados/tratados/`](dados/tratados) | As quatro views do modelo em CSV, já tratadas (mesmo conteúdo que o Power BI importa) |
| [`sql/`](sql) | Scripts de criação das tabelas e das views no PostgreSQL |
| [`imagens/`](imagens) | Prints das três páginas do dashboard |

O `.pbix` se conecta a um banco PostgreSQL local. Para atualizar os dados em outra máquina, é preciso recriar o banco com os scripts de `sql/` ou apontar as consultas para os CSVs de `dados/tratados/`.

## Ferramentas

PostgreSQL, Power BI Desktop (Power Query e DAX).

## Autor

Thiago Miranda, engenheiro de produção.
