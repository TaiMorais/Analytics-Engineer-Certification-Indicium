# Modelo semântico no Power BI

No Power BI Desktop, selecione **Obter dados → Azure Databricks** e informe o hostname e o HTTP Path da conexão do SQL Warehouse. Autentique-se com a credencial autorizada da sua conta. No Navegador, selecione as 10 tabelas Gold em `fea_academy.analytics` e use o modo **Importação** para a volumetria atual. Confira se as chaves correspondentes possuem o mesmo tipo e desative ou remova relações adicionais detectadas automaticamente.

Datas usam chaves inteiras. As demais SKs e FKs usam texto de 64 caracteres. Atualize as relações existentes para os pares abaixo e conserve os identificadores naturais para auditoria e para as medidas que contam pedidos.

## Relacionamentos ativos

| Lado 1 | Lado muitos | Filtro |
|---|---|---|
| `dim_product[sk_product]` | `fct_sales[fk_product]` | Único, dimensão → fato |
| `dim_customer[sk_customer]` | `fct_sales[fk_customer]` | Único, dimensão → fato |
| `dim_date[sk_date]` | `fct_sales[fk_date]` | Único, dimensão → fato |
| `dim_geography[sk_geography]` | `fct_sales[fk_geography]` | Único, dimensão → fato |
| `dim_credit_card[sk_credit_card]` | `fct_sales[fk_credit_card]` | Único, dimensão → fato |
| `dim_order_status[sk_order_status]` | `fct_sales[fk_order_status]` | Único, dimensão → fato |
| `dim_order[sk_order]` | `fct_sales[fk_order]` | Único, dimensão → fato |
| `dim_order[sk_order]` | `bridge_sales_reason[fk_order]` | Ambos |
| `dim_sales_reason[sk_sales_reason]` | `bridge_sales_reason[fk_sales_reason]` | Único, dimensão → bridge |

O filtro de motivo percorre `dim_sales_reason → bridge_sales_reason → dim_order → fct_sales`. A seleção de vários motivos filtra o conjunto de chaves distintas em `dim_order`. O filtro cruza a seleção das demais dimensões na fato. Use campos das dimensões nos filtros e medidas da fato nos valores. Oculte as chaves técnicas e as tabelas auxiliares `dim_order` e `bridge_sales_reason` da lista de campos após estabelecer as relações.

Marque `dim_date` como tabela de datas usando `date_day`. Ordene `month_name` por `month` e use `year_month` para séries mensais. Preserve a precisão decimal durante a importação e formate as medidas monetárias para duas casas. A conversão para Número Decimal Fixo no Power BI limita a escala a quatro casas e deve ser precedida de reconciliação se adotada.

## Medidas DAX

Crie cada medida separadamente. Em ambientes com separador DAX regional, use o separador configurado no Power BI.

```dax
Pedidos = DISTINCTCOUNT(fct_sales[sales_order_id])

Unidades = SUM(fct_sales[quantity])

Receita Bruta = SUM(fct_sales[gross_revenue])

Descontos = SUM(fct_sales[discount_amount])

Valor Total das Transações = SUM(fct_sales[net_revenue])

Ticket Médio = DIVIDE([Valor Total das Transações], [Pedidos])

Taxa de Desconto = DIVIDE([Descontos], [Receita Bruta])
```

## Configuração dos visuais

| Pergunta | Configuração |
|---|---|
| A | Matriz com Pedidos, Unidades e Valor Total das Transações. Use produto, tipo de cartão, motivo, data, cliente, status, cidade, estado e país das dimensões. |
| B | Ordene produtos por Ticket Médio. Use `year_month`, `year`, `city_label`, `state_name` e `country_name` para segmentar o contexto. |
| C | Aplique filtro visual Top N 10 por Valor Total das Transações sobre clientes. Use o identificador em conjunto com o nome se houver homônimos. |
| D | Aplique filtro visual Top N 5 por Valor Total das Transações sobre `city_label`. |
| E | Use `year_month` e `year` como eixo para Pedidos, Unidades e Valor Total das Transações. |
| F | Filtre `reason_type = Promotion` e ordene os produtos por Unidades, em ordem decrescente. A referência é Water Bottle - 30 oz., com 546 unidades. |

Ao validar o filtro de motivos, selecione dois motivos simultaneamente e compare o cartão de Receita Bruta com a linha `multiple_reasons` da análise SQL. Uma matriz por motivo recalcula o total geral no contexto correspondente. Subtotais individuais podem se sobrepor.

[Conector Databricks no Power Query](https://learn.microsoft.com/en-us/power-query/connectors/databricks) · [Relacionamentos muitos-para-muitos no Power BI](https://learn.microsoft.com/power-bi/guidance/relationships-many-to-many)
