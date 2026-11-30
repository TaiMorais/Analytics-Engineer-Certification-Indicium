# Modelo dimensional

Organizei as transformações em arquitetura Medalhão sobre a origem Raw/Landing, `fea_academy.adventure_works`.

| Camada | Materialização | Responsabilidade |
|---|---|---|
| Bronze · staging | View | Ler uma tabela via `source()`, selecionar, renomear, tipar e limpar espaços. Preserva o grão e todas as linhas, inclusive a de Namibia. |
| Silver · intermediate | View | Aplicar regras de qualidade, consolidar entidades e calcular métricas de itens com `ref()`. |
| Gold · marts | Tabela | Publicar dimensões, fato e bridge com chaves estáveis para consumo. |

Mantive o schema físico `fea_academy.analytics` para preservar as relações existentes e manter a entrega na configuração já validada. O enunciado limita o schema de origem a `adventure_works`. A segregação física introduziria destinos adicionais e mudaria os nomes qualificados da Gold. Em uma eventual migração, a configuração nativa `+schema` do dbt acrescenta o sufixo ao schema do target por padrão, por exemplo `analytics` + `bronze` para `analytics_bronze`. Essa migração depende de validar o escopo do enunciado, as permissões e os consumidores.

## Silver

| Modelo | Grão | Dependências diretas e tratamento |
|---|---|---|
| `int_products_enriched` | Produto | `stg_product`, `stg_product_subcategory`, `stg_product_category`. Consolida a hierarquia por LEFT JOIN e mantém a classificação ausente. |
| `int_customers_enriched` | Cliente | `stg_customer`, `stg_person`, `stg_store`. Classifica por loja, compõe o nome e usa o ID como fallback. |
| `int_country_region_valid` | Código de país | `stg_country_region`. Exclui a linha sem chave e testa o domínio resultante. |
| `int_geography_enriched` | Endereço | `stg_address`, `stg_state_province`, `int_country_region_valid`. Consolida a hierarquia e compõe `city_label`. |
| `int_sales_order_items_enriched` | Item de pedido | `stg_sales_order_detail`, `stg_sales_order_header`. Enriquece com cabeçalho, aplica o membro sintético do cartão, gera SHA-256 e calcula as métricas em decimal. |
| `int_sales_order_reasons` | Pedido e motivo | `stg_order_sales_reason`, `stg_sales_order_header`. Preserva os pares reais e atribui `-1` a pedidos sem associação. |

A Gold projeta as entidades preparadas na Silver. O calendário, os membros sintéticos das dimensões de cartão e motivo, a projeção simples da chave de pedido e o pequeno mapeamento estático de status permanecem na Gold como contratos dimensionais.

## Gold · marts

| Modelo | Grão | PK | Chave natural | Tabelas de origem |
|---|---|---|---|---|
| `dim_product` | Produto | `sk_product` | `product_id` | `production_product`, `production_productsubcategory`, `production_productcategory` |
| `dim_customer` | Cliente | `sk_customer` | `customer_id` | `sales_customer`, `person_person`, `sales_store` |
| `dim_date` | Dia | `sk_date` | `date_day` | `sales_salesorderheader` |
| `dim_geography` | Endereço de entrega | `sk_geography` | `ship_to_address_id` | `person_address`, `person_stateprovince`, `person_countryregion` |
| `dim_credit_card` | Cartão ou membro sintético | `sk_credit_card` | `credit_card_id` | `sales_creditcard` |
| `dim_order_status` | Código de status | `sk_order_status` | `order_status_id` | `mapeamento oficial AdventureWorks` |
| `dim_order` | Pedido | `sk_order` | `sales_order_id` | `sales_salesorderheader` |
| `dim_sales_reason` | Motivo ou membro sintético | `sk_sales_reason` | `sales_reason_id` | `sales_salesreason` |
| `fct_sales` | Item do pedido | `sk_sales_item` | `sales_order_id + sales_order_detail_id` | `sales_salesorderdetail`, `sales_salesorderheader` |
| `bridge_sales_reason` | Associação pedido–motivo | `fk_order + fk_sales_reason` | `sales_order_id + sales_reason_id` | `sales_salesorderheadersalesreason`, `sales_salesorderheader` |

As dimensões usam SHA-256 sobre a representação decimal da chave natural, com exceção de `sk_date`, que é um inteiro AAAAMMDD. O item usa SHA-256 da dupla de identificadores separados por dois-pontos. As FKs usam a mesma expressão que sua PK de destino. Os membros “Não informado” usam a chave natural -1 e a mesma derivação determinística dos demais membros.

Na EDA identifiquei a granularidade de item e a relação N:M de pedidos e motivos. Durante a implementação, consolidei as hierarquias na Silver e acrescentei a dimensão de pedidos para propagar filtros de motivos sem multiplicar a receita. A revisão pelos critérios oficiais separou chaves naturais, substitutas e estrangeiras.

A bridge resolve a relação N:M em dois relacionamentos 1:N. A dimensão de pedidos também se relaciona com os itens da fato. As direções de filtro estão no [guia do Power BI](power_bi_model.md).

## Diagrama

```mermaid
erDiagram
    dim_product {
        string sk_product PK "Produto"
        bigint product_id
        string product_name
        string product_subcategory_name
        string product_category_name
    }
    dim_customer {
        string sk_customer PK "Cliente"
        bigint customer_id
        string customer_name
        string customer_type
    }
    dim_date {
        int sk_date PK "Dia"
        date date_day
        int year
        int quarter
        int month
        string year_month
    }
    dim_geography {
        string sk_geography PK "Endereço de entrega"
        bigint ship_to_address_id
        string city_label
        string state_name
        string country_name
    }
    dim_credit_card {
        string sk_credit_card PK "Cartão ou membro sintético"
        bigint credit_card_id
        string card_type
    }
    dim_order_status {
        string sk_order_status PK "Código de status"
        int order_status_id
        string order_status_name
    }
    dim_order {
        string sk_order PK "Pedido"
        bigint sales_order_id
    }
    dim_sales_reason {
        string sk_sales_reason PK "Motivo ou membro sintético"
        bigint sales_reason_id
        string reason_name
        string reason_type
    }
    fct_sales {
        string sk_sales_item PK "Item do pedido"
        string fk_product FK
        string fk_customer FK
        int fk_date FK
        string fk_geography FK
        string fk_credit_card FK
        string fk_order_status FK
        string fk_order FK
        bigint sales_order_id
        bigint sales_order_detail_id
        int quantity
        decimal unit_price
        decimal unit_price_discount
        decimal gross_revenue
        decimal discount_amount
        decimal net_revenue
    }
    bridge_sales_reason {
        string fk_order PK, FK
        string fk_sales_reason PK, FK
        bigint sales_order_id
        bigint sales_reason_id
    }
    dim_product ||--o{ fct_sales : fk_product
    dim_customer ||--o{ fct_sales : fk_customer
    dim_date ||--o{ fct_sales : fk_date
    dim_geography ||--o{ fct_sales : fk_geography
    dim_credit_card ||--o{ fct_sales : fk_credit_card
    dim_order_status ||--o{ fct_sales : fk_order_status
    dim_order ||--|{ fct_sales : fk_order
    dim_order ||--|{ bridge_sales_reason : fk_order
    dim_sales_reason ||--o{ bridge_sales_reason : fk_sales_reason
```

[Versão editável no draw.io](dimensional_model.drawio) · [Diagrama em PDF](dimensional_model.pdf)
