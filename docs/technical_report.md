# Relatório técnico da implementação final

## Árvore de arquivos

```text
.
├── analyses/
│   └── validate_sales.sql
├── docs/
│   ├── audit_initial.md
│   ├── business_rules.md
│   ├── dimensional_model.drawio
│   ├── dimensional_model.md
│   ├── dimensional_model.pdf
│   ├── evaluation_checklist.md
│   ├── field_quality_audit.md
│   ├── git_delivery_plan.md
│   ├── power_bi_model.md
│   └── technical_report.md
├── macros/
│   ├── same_grain.sql
│   ├── same_row_count.sql
│   ├── surrogate_key.sql
│   ├── unique_combination.sql
│   └── valid_source_casts.sql
├── models/
│   ├── intermediate/
│   │   ├── person/
│   │   │   ├── _person.yml
│   │   │   ├── int_country_region_valid.sql
│   │   │   └── int_geography_enriched.sql
│   │   ├── production/
│   │   │   ├── _production.yml
│   │   │   └── int_products_enriched.sql
│   │   └── sales/
│   │       ├── _sales.yml
│   │       ├── int_customers_enriched.sql
│   │       ├── int_sales_order_items_enriched.sql
│   │       └── int_sales_order_reasons.sql
│   ├── marts/
│   │   ├── bridges/
│   │   │   ├── _bridges.yml
│   │   │   └── bridge_sales_reason.sql
│   │   ├── dimensions/
│   │   │   ├── _dimensions.yml
│   │   │   ├── dim_credit_card.sql
│   │   │   ├── dim_customer.sql
│   │   │   ├── dim_date.sql
│   │   │   ├── dim_geography.sql
│   │   │   ├── dim_order.sql
│   │   │   ├── dim_order_status.sql
│   │   │   ├── dim_product.sql
│   │   │   └── dim_sales_reason.sql
│   │   └── facts/
│   │       ├── _facts.yml
│   │       └── fct_sales.sql
│   └── staging/
│       ├── person/
│       │   ├── _person.yml
│       │   ├── stg_address.sql
│       │   ├── stg_country_region.sql
│       │   ├── stg_person.sql
│       │   └── stg_state_province.sql
│       ├── production/
│       │   ├── _production.yml
│       │   ├── stg_product.sql
│       │   ├── stg_product_category.sql
│       │   └── stg_product_subcategory.sql
│       ├── sales/
│       │   ├── _sales.yml
│       │   ├── stg_credit_card.sql
│       │   ├── stg_customer.sql
│       │   ├── stg_order_sales_reason.sql
│       │   ├── stg_sales_order_detail.sql
│       │   ├── stg_sales_order_header.sql
│       │   ├── stg_sales_reason.sql
│       │   └── stg_store.sql
│       └── source.yml
├── notebooks/
│   └── exploratory_data_analysis.ipynb
├── scripts/
│   └── lint_macro_sql.py
├── tests/
│   ├── gold/
│   │   ├── assert_annual_sales_reference.sql
│   │   ├── assert_bridge_reason_coverage.sql
│   │   ├── assert_promotion_reference.sql
│   │   └── assert_sales_grain_and_totals.sql
│   ├── silver/
│   │   └── assert_valid_sale_items.sql
│   └── assert_gross_revenue_2011.sql
├── .gitignore
├── .pre-commit-config.yaml
├── .sqlfluff
├── .sqlfluffignore
├── README.md
├── dbt_project.yml
└── requirements.txt
```

## Modelos, grão e linhagem

Raw/Landing fornece 14 tabelas, staging materializa 14 views, intermediate materializa seis views e marts materializa dez tabelas. Os modelos usam `fea_academy.analytics` para escrita e leem exclusivamente `fea_academy.adventure_works` como origem.

| Camada | Modelo | Grão e finalidade | Dependências diretas |
|---|---|---|---|
| intermediate | `int_country_region_valid` | Um país por código. Exclui países sem chave, incluindo Namibia. | stg_country_region |
| intermediate | `int_customers_enriched` | Um cliente. Consolida pessoa e loja e aplica classificação e identificação alternativa. | stg_customer, stg_store, stg_person |
| intermediate | `int_geography_enriched` | Um endereço de entrega. Consolida estados e países válidos. | stg_address, stg_state_province, int_country_region_valid |
| intermediate | `int_products_enriched` | Um produto. Consolida a hierarquia preservando produtos sem classificação. | stg_product, stg_product_subcategory, stg_product_category |
| intermediate | `int_sales_order_items_enriched` | Um item de pedido. Enriquece com cabeçalho e calcula receitas e desconto em decimal. | stg_sales_order_detail, stg_sales_order_header |
| intermediate | `int_sales_order_reasons` | Um par pedido e motivo. Atribui -1 exclusivamente a pedidos sem motivo. | stg_order_sales_reason, stg_sales_order_header |
| marts | `bridge_sales_reason` | Pares de pedido e motivo para propagação de filtros. Chave primária composta por fk_order e fk_sales_reason. Pedidos sem motivo têm um par sintético. Propaga a seleção de motivos para os pedidos e preserva um único par por associação. | int_sales_order_reasons |
| marts | `dim_credit_card` | Tipo por cartão cadastrado. A chave -1 indica ausência de cartão registrado. Chave primária substituta sk_credit_card. Chave natural credit_card_id. Fornece o tipo de cartão para segmentar as transações. | stg_credit_card |
| marts | `dim_customer` | Cadastro por cliente. Classificação pelo vínculo a loja e fallback Cliente seguido do ID. Chave primária substituta sk_customer. Chave natural customer_id. Permite segmentar vendas, comparar perfis e ordenar clientes por receita. | int_customers_enriched |
| marts | `dim_date` | Calendário diário contínuo entre a primeira e a última data de pedido. Chave primária substituta sk_date. Chave natural date_day. Fornece a referência diária e as hierarquias para séries mensais e anuais. | stg_sales_order_header |
| marts | `dim_geography` | Hierarquia geográfica por endereço de entrega. Chave primária substituta sk_geography. Chave natural ship_to_address_id. Permite agrupar vendas por cidade, estado ou país do endereço de entrega. | int_geography_enriched |
| marts | `dim_order` | Uma linha por pedido. Permite propagar filtros de motivo à fato no Power BI. Chave primária substituta sk_order. Chave natural sales_order_id. Ancoragem da propagação de filtros da bridge para os itens. | stg_sales_order_header |
| marts | `dim_order_status` | Descrição por código oficial do AdventureWorks. Todos os status entram nas métricas. Chave primária substituta sk_order_status. Chave natural order_status_id. Fornece o rótulo oficial para segmentar os pedidos por status. | mapeamento oficial |
| marts | `dim_product` | Cadastro e hierarquia comercial, incluindo produtos sem classificação. Chave primária substituta sk_product. Chave natural product_id. Permite filtrar e agrupar a receita e o ticket por produto, subcategoria e categoria. | int_products_enriched |
| marts | `dim_sales_reason` | Cadastro por motivo. A chave -1 indica ausência de motivo registrado no pedido. Chave primária substituta sk_sales_reason. Chave natural sales_reason_id. Fornece os motivos e tipos usados nos filtros de vendas. | stg_sales_reason |
| marts | `fct_sales` | Uma linha por item de pedido. Receita comercial calculada em decimal a partir de preço, quantidade e desconto do item, excluindo impostos e frete. Chave primária sk_sales_item e chave natural composta pelo pedido e detalhe. Base de receita bruta, desconto, receita líquida, unidades, pedidos distintos e ticket dinâmico. | int_sales_order_items_enriched |
| staging | `stg_address` | Projeção tipada de person_address. Grão da origem e chave natural ship_to_address_id. | person_address |
| staging | `stg_country_region` | Projeção tipada de person_countryregion. Grão da origem e chave natural country_code. | person_countryregion |
| staging | `stg_credit_card` | Projeção tipada de sales_creditcard. Grão da origem e chave natural credit_card_id. | sales_creditcard |
| staging | `stg_customer` | Projeção tipada de sales_customer. Grão da origem e chave natural customer_id. | sales_customer |
| staging | `stg_order_sales_reason` | Projeção tipada de sales_salesorderheadersalesreason. Grão da origem e chave natural sales_order_id + sales_reason_id. | sales_salesorderheadersalesreason |
| staging | `stg_person` | Projeção tipada de person_person. Grão da origem e chave natural person_id. | person_person |
| staging | `stg_product` | Projeção tipada de production_product. Grão da origem e chave natural product_id. | production_product |
| staging | `stg_product_category` | Projeção tipada de production_productcategory. Grão da origem e chave natural product_category_id. | production_productcategory |
| staging | `stg_product_subcategory` | Projeção tipada de production_productsubcategory. Grão da origem e chave natural product_subcategory_id. | production_productsubcategory |
| staging | `stg_sales_order_detail` | Projeção tipada de sales_salesorderdetail. Grão da origem e chave natural sales_order_id + sales_order_detail_id. | sales_salesorderdetail |
| staging | `stg_sales_order_header` | Projeção tipada de sales_salesorderheader. Grão da origem e chave natural sales_order_id. | sales_salesorderheader |
| staging | `stg_sales_reason` | Projeção tipada de sales_salesreason. Grão da origem e chave natural sales_reason_id. | sales_salesreason |
| staging | `stg_state_province` | Projeção tipada de person_stateprovince. Grão da origem e chave natural state_province_id. | person_stateprovince |
| staging | `stg_store` | Projeção tipada de sales_store. Grão da origem e chave natural store_id. | sales_store |

A [auditoria de campos](field_quality_audit.md) detalha ocorrências e tratamentos. A [auditoria inicial](audit_initial.md) descreve os tipos brutos e os casts de cada staging. As projeções continuam preservando o grão e o registro da Namíbia é tratado em intermediate.

## Chaves e contratos

A [convenção de chaves](dimensional_model.md) distingue campos naturais, SKs e FKs. A conferência comparou os YAML com o catálogo físico e comparou os diagramas com as nove relações testadas no dbt.

As **68 colunas** dos dez marts têm descrição. A comparação encontrou zero colunas físicas sem YAML, zero colunas documentadas inexistentes e zero FKs de tipo divergente.

| Mart | Coluna e tipo físico |
|---|---|
| `bridge_sales_reason` | `fk_order` string, `fk_sales_reason` string, `sales_order_id` bigint, `sales_reason_id` bigint |
| `dim_credit_card` | `sk_credit_card` string, `credit_card_id` bigint, `card_type` string |
| `dim_customer` | `sk_customer` string, `customer_id` bigint, `customer_type` string, `customer_name` string |
| `dim_date` | `sk_date` integer, `date_day` date, `year` integer, `quarter` integer, `month` integer, `month_name` string, `year_month` string, `day_of_month` integer, `day_of_week` integer |
| `dim_geography` | `sk_geography` string, `ship_to_address_id` bigint, `city` string, `state_province_id` bigint, `state_name` string, `country_code` string, `country_name` string, `city_label` string |
| `dim_order` | `sk_order` string, `sales_order_id` bigint |
| `dim_order_status` | `sk_order_status` string, `order_status_id` integer, `order_status_name` string |
| `dim_product` | `sk_product` string, `product_id` bigint, `product_name` string, `product_number` string, `product_subcategory_id` bigint, `product_subcategory_name` string, `product_category_id` bigint, `product_category_name` string |
| `dim_sales_reason` | `sk_sales_reason` string, `sales_reason_id` bigint, `reason_name` string, `reason_type` string |
| `fct_sales` | `sk_sales_item` string, `fk_order` string, `fk_product` string, `fk_customer` string, `fk_date` integer, `fk_geography` string, `fk_credit_card` string, `fk_order_status` string, `sales_order_id` bigint, `sales_order_detail_id` bigint, `product_id` bigint, `customer_id` bigint, `order_date` date, `ship_to_address_id` bigint, `credit_card_id` bigint, `order_status_id` integer, `online_order_flag` boolean, `quantity` integer, `unit_price` decimal(15,4), `unit_price_discount` decimal(10,8), `gross_revenue` decimal(26,4), `discount_amount` decimal(37,12), `net_revenue` decimal(38,12) |

## Matriz de testes genéricos

| Camada | Fonte ou modelo | Campo ou grão | Teste e finalidade | Severidade | Argumentos |
|---|---|---|---|---|---|
| Raw | `person_address` | addressid | `not_null` · Preenchimento obrigatório | ERROR | — |
| Raw | `person_address` | stateprovinceid | `not_null` · Preenchimento obrigatório | ERROR | — |
| Raw | `person_countryregion` | countryregioncode | `not_null` · Preenchimento obrigatório | warn | — |
| Raw | `person_person` | businessentityid | `not_null` · Preenchimento obrigatório | ERROR | — |
| Raw | `person_stateprovince` | countryregioncode | `not_null` · Preenchimento obrigatório | ERROR | — |
| Raw | `person_stateprovince` | stateprovinceid | `not_null` · Preenchimento obrigatório | ERROR | — |
| Raw | `production_product` | productid | `not_null` · Preenchimento obrigatório | ERROR | — |
| Raw | `production_productcategory` | productcategoryid | `not_null` · Preenchimento obrigatório | ERROR | — |
| Raw | `production_productsubcategory` | productcategoryid | `not_null` · Preenchimento obrigatório | ERROR | — |
| Raw | `production_productsubcategory` | productsubcategoryid | `not_null` · Preenchimento obrigatório | ERROR | — |
| Raw | `sales_creditcard` | creditcardid | `not_null` · Preenchimento obrigatório | ERROR | — |
| Raw | `sales_customer` | customerid | `not_null` · Preenchimento obrigatório | ERROR | — |
| Raw | `sales_salesorderdetail` | productid | `not_null` · Preenchimento obrigatório | ERROR | — |
| Raw | `sales_salesorderdetail` | salesorderdetailid | `not_null` · Preenchimento obrigatório | ERROR | — |
| Raw | `sales_salesorderdetail` | salesorderid | `not_null` · Preenchimento obrigatório | ERROR | — |
| Raw | `sales_salesorderheader` | customerid | `not_null` · Preenchimento obrigatório | ERROR | — |
| Raw | `sales_salesorderheader` | salesorderid | `not_null` · Preenchimento obrigatório | ERROR | — |
| Raw | `sales_salesorderheader` | shiptoaddressid | `not_null` · Preenchimento obrigatório | ERROR | — |
| Raw | `sales_salesorderheadersalesreason` | salesorderid | `not_null` · Preenchimento obrigatório | ERROR | — |
| Raw | `sales_salesorderheadersalesreason` | salesreasonid | `not_null` · Preenchimento obrigatório | ERROR | — |
| Raw | `sales_salesreason` | salesreasonid | `not_null` · Preenchimento obrigatório | ERROR | — |
| Raw | `sales_store` | businessentityid | `not_null` · Preenchimento obrigatório | ERROR | — |
| Raw | `person_address` | stateprovinceid | `relationships` · Existência na relação de destino | ERROR | to=source('adventure_works', 'person_stateprovince'), field=stateprovinceid |
| Raw | `person_stateprovince` | countryregioncode | `relationships` · Existência na relação de destino | ERROR | to=source('adventure_works', 'person_countryregion'), field=countryregioncode |
| Raw | `production_product` | productsubcategoryid | `relationships` · Existência na relação de destino | ERROR | to=source('adventure_works', 'production_productsubcategory'), field=productsubcategoryid |
| Raw | `production_productsubcategory` | productcategoryid | `relationships` · Existência na relação de destino | ERROR | to=source('adventure_works', 'production_productcategory'), field=productcategoryid |
| Raw | `sales_customer` | personid | `relationships` · Existência na relação de destino | ERROR | to=source('adventure_works', 'person_person'), field=businessentityid |
| Raw | `sales_customer` | storeid | `relationships` · Existência na relação de destino | ERROR | to=source('adventure_works', 'sales_store'), field=businessentityid |
| Raw | `sales_salesorderdetail` | productid | `relationships` · Existência na relação de destino | ERROR | to=source('adventure_works', 'production_product'), field=productid |
| Raw | `sales_salesorderdetail` | salesorderid | `relationships` · Existência na relação de destino | ERROR | to=source('adventure_works', 'sales_salesorderheader'), field=salesorderid |
| Raw | `sales_salesorderheader` | creditcardid | `relationships` · Existência na relação de destino | ERROR | to=source('adventure_works', 'sales_creditcard'), field=creditcardid |
| Raw | `sales_salesorderheader` | customerid | `relationships` · Existência na relação de destino | ERROR | to=source('adventure_works', 'sales_customer'), field=customerid |
| Raw | `sales_salesorderheader` | shiptoaddressid | `relationships` · Existência na relação de destino | ERROR | to=source('adventure_works', 'person_address'), field=addressid |
| Raw | `sales_salesorderheadersalesreason` | salesorderid | `relationships` · Existência na relação de destino | ERROR | to=source('adventure_works', 'sales_salesorderheader'), field=salesorderid |
| Raw | `sales_salesorderheadersalesreason` | salesreasonid | `relationships` · Existência na relação de destino | ERROR | to=source('adventure_works', 'sales_salesreason'), field=salesreasonid |
| Raw | `person_address` | addressid | `unique` · Unicidade da chave | ERROR | — |
| Raw | `person_countryregion` | countryregioncode | `unique` · Unicidade da chave | ERROR | — |
| Raw | `person_person` | businessentityid | `unique` · Unicidade da chave | ERROR | — |
| Raw | `person_stateprovince` | stateprovinceid | `unique` · Unicidade da chave | ERROR | — |
| Raw | `production_product` | productid | `unique` · Unicidade da chave | ERROR | — |
| Raw | `production_productcategory` | productcategoryid | `unique` · Unicidade da chave | ERROR | — |
| Raw | `production_productsubcategory` | productsubcategoryid | `unique` · Unicidade da chave | ERROR | — |
| Raw | `sales_creditcard` | creditcardid | `unique` · Unicidade da chave | ERROR | — |
| Raw | `sales_customer` | customerid | `unique` · Unicidade da chave | ERROR | — |
| Raw | `sales_salesorderheader` | salesorderid | `unique` · Unicidade da chave | ERROR | — |
| Raw | `sales_salesreason` | salesreasonid | `unique` · Unicidade da chave | ERROR | — |
| Raw | `sales_store` | businessentityid | `unique` · Unicidade da chave | ERROR | — |
| Raw | `sales_salesorderdetail` | salesorderid, salesorderdetailid | `unique_combination` · Unicidade do grão composto | ERROR | — |
| Raw | `sales_salesorderheadersalesreason` | salesorderid, salesreasonid | `unique_combination` · Unicidade do grão composto | ERROR | — |
| marts | `bridge_sales_reason` | fk_order | `not_null` · Preenchimento obrigatório | ERROR | — |
| marts | `bridge_sales_reason` | fk_sales_reason | `not_null` · Preenchimento obrigatório | ERROR | — |
| marts | `bridge_sales_reason` | fk_order | `relationships` · Existência na relação de destino | ERROR | to=ref('dim_order'), field=sk_order |
| marts | `bridge_sales_reason` | fk_sales_reason | `relationships` · Existência na relação de destino | ERROR | to=ref('dim_sales_reason'), field=sk_sales_reason |
| marts | `bridge_sales_reason` | fk_order, fk_sales_reason | `unique_combination` · Unicidade do grão composto | ERROR | — |
| marts | `dim_credit_card` | sk_credit_card | `not_null` · Preenchimento obrigatório | ERROR | — |
| marts | `dim_credit_card` | sk_credit_card | `unique` · Unicidade da chave | ERROR | — |
| marts | `dim_customer` | sk_customer | `not_null` · Preenchimento obrigatório | ERROR | — |
| marts | `dim_customer` | sk_customer | `unique` · Unicidade da chave | ERROR | — |
| marts | `dim_date` | sk_date | `not_null` · Preenchimento obrigatório | ERROR | — |
| marts | `dim_date` | sk_date | `unique` · Unicidade da chave | ERROR | — |
| marts | `dim_geography` | sk_geography | `not_null` · Preenchimento obrigatório | ERROR | — |
| marts | `dim_geography` | sk_geography | `unique` · Unicidade da chave | ERROR | — |
| marts | `dim_order` | sk_order | `not_null` · Preenchimento obrigatório | ERROR | — |
| marts | `dim_order` | sk_order | `unique` · Unicidade da chave | ERROR | — |
| marts | `dim_order_status` | sk_order_status | `not_null` · Preenchimento obrigatório | ERROR | — |
| marts | `dim_order_status` | sk_order_status | `unique` · Unicidade da chave | ERROR | — |
| marts | `dim_product` | sk_product | `not_null` · Preenchimento obrigatório | ERROR | — |
| marts | `dim_product` | sk_product | `unique` · Unicidade da chave | ERROR | — |
| marts | `dim_sales_reason` | sk_sales_reason | `not_null` · Preenchimento obrigatório | ERROR | — |
| marts | `dim_sales_reason` | sk_sales_reason | `unique` · Unicidade da chave | ERROR | — |
| marts | `fct_sales` | fk_credit_card | `not_null` · Preenchimento obrigatório | ERROR | — |
| marts | `fct_sales` | fk_customer | `not_null` · Preenchimento obrigatório | ERROR | — |
| marts | `fct_sales` | fk_date | `not_null` · Preenchimento obrigatório | ERROR | — |
| marts | `fct_sales` | fk_geography | `not_null` · Preenchimento obrigatório | ERROR | — |
| marts | `fct_sales` | fk_order | `not_null` · Preenchimento obrigatório | ERROR | — |
| marts | `fct_sales` | fk_order_status | `not_null` · Preenchimento obrigatório | ERROR | — |
| marts | `fct_sales` | fk_product | `not_null` · Preenchimento obrigatório | ERROR | — |
| marts | `fct_sales` | sk_sales_item | `not_null` · Preenchimento obrigatório | ERROR | — |
| marts | `fct_sales` | fk_credit_card | `relationships` · Existência na relação de destino | ERROR | to=ref('dim_credit_card'), field=sk_credit_card |
| marts | `fct_sales` | fk_customer | `relationships` · Existência na relação de destino | ERROR | to=ref('dim_customer'), field=sk_customer |
| marts | `fct_sales` | fk_date | `relationships` · Existência na relação de destino | ERROR | to=ref('dim_date'), field=sk_date |
| marts | `fct_sales` | fk_geography | `relationships` · Existência na relação de destino | ERROR | to=ref('dim_geography'), field=sk_geography |
| marts | `fct_sales` | fk_order | `relationships` · Existência na relação de destino | ERROR | to=ref('dim_order'), field=sk_order |
| marts | `fct_sales` | fk_order_status | `relationships` · Existência na relação de destino | ERROR | to=ref('dim_order_status'), field=sk_order_status |
| marts | `fct_sales` | fk_product | `relationships` · Existência na relação de destino | ERROR | to=ref('dim_product'), field=sk_product |
| marts | `fct_sales` | sales_order_id, sales_order_detail_id | `unique_combination` · Unicidade do grão composto | ERROR | — |
| marts | `fct_sales` | sk_sales_item | `unique` · Unicidade da chave | ERROR | — |
| intermediate | `int_country_region_valid` | country_code | `not_null` · Preenchimento obrigatório | ERROR | — |
| intermediate | `int_country_region_valid` | country_code | `unique` · Unicidade da chave | ERROR | — |
| intermediate | `int_customers_enriched` | customer_name | `not_null` · Preenchimento obrigatório | ERROR | — |
| intermediate | `int_customers_enriched` | customer_id | `same_grain` · Preservação do conjunto e multiplicidade das chaves | ERROR | compare_model=ref('stg_customer') |
| intermediate | `int_geography_enriched` | country_code | `not_null` · Preenchimento obrigatório | ERROR | — |
| intermediate | `int_geography_enriched` | state_province_id | `not_null` · Preenchimento obrigatório | ERROR | — |
| intermediate | `int_geography_enriched` | country_code | `relationships` · Existência na relação de destino | ERROR | to=ref('int_country_region_valid'), field=country_code |
| intermediate | `int_geography_enriched` | state_province_id | `relationships` · Existência na relação de destino | ERROR | to=ref('stg_state_province'), field=state_province_id |
| intermediate | `int_geography_enriched` | ship_to_address_id | `same_grain` · Preservação do conjunto e multiplicidade das chaves | ERROR | compare_model=ref('stg_address') |
| intermediate | `int_products_enriched` | product_category_id | `relationships` · Existência na relação de destino | ERROR | to=ref('stg_product_category'), field=product_category_id |
| intermediate | `int_products_enriched` | product_subcategory_id | `relationships` · Existência na relação de destino | ERROR | to=ref('stg_product_subcategory'), field=product_subcategory_id |
| intermediate | `int_products_enriched` | product_id | `same_grain` · Preservação do conjunto e multiplicidade das chaves | ERROR | compare_model=ref('stg_product') |
| intermediate | `int_sales_order_items_enriched` | order_status_id | `accepted_values` · Validade no domínio | ERROR | values=[1, 2, 3, 4, 5, 6], quote=False |
| intermediate | `int_sales_order_items_enriched` | order_status_id | `not_null` · Preenchimento obrigatório | ERROR | — |
| intermediate | `int_sales_order_items_enriched` | sales_order_id | `relationships` · Existência na relação de destino | ERROR | to=ref('stg_sales_order_header'), field=sales_order_id |
| intermediate | `int_sales_order_items_enriched` | sales_order_id, sales_order_detail_id | `same_grain` · Preservação do conjunto e multiplicidade das chaves | ERROR | compare_model=ref('stg_sales_order_detail') |
| intermediate | `int_sales_order_reasons` | sales_order_id | `relationships` · Existência na relação de destino | ERROR | to=ref('stg_sales_order_header'), field=sales_order_id |
| intermediate | `int_sales_order_reasons` | sales_order_id, sales_reason_id | `unique_combination` · Unicidade do grão composto | ERROR | — |
| staging | `stg_address` | ship_to_address_id | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_address` | state_province_id | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_address` | modelo | `same_row_count` · Preservação de quantidade de linhas | ERROR | compare_model=source('adventure_works', 'person_address') |
| staging | `stg_address` | ship_to_address_id | `unique` · Unicidade da chave | ERROR | — |
| staging | `stg_country_region` | modelo | `same_row_count` · Preservação de quantidade de linhas | ERROR | compare_model=source('adventure_works', 'person_countryregion') |
| staging | `stg_country_region` | country_code | `unique` · Unicidade da chave | ERROR | — |
| staging | `stg_credit_card` | credit_card_id | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_credit_card` | modelo | `same_row_count` · Preservação de quantidade de linhas | ERROR | compare_model=source('adventure_works', 'sales_creditcard') |
| staging | `stg_credit_card` | credit_card_id | `unique` · Unicidade da chave | ERROR | — |
| staging | `stg_customer` | customer_id | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_customer` | modelo | `same_row_count` · Preservação de quantidade de linhas | ERROR | compare_model=source('adventure_works', 'sales_customer') |
| staging | `stg_customer` | customer_id | `unique` · Unicidade da chave | ERROR | — |
| staging | `stg_customer` | modelo | `valid_source_casts` · Conversão sem perda | ERROR | raw_source=source('adventure_works', 'sales_customer'), invalid_conditions=['personid <> cast(personid as bigint)', 'storeid <> cast(storeid as bigint)'] |
| staging | `stg_order_sales_reason` | sales_order_id | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_order_sales_reason` | sales_reason_id | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_order_sales_reason` | modelo | `same_row_count` · Preservação de quantidade de linhas | ERROR | compare_model=source('adventure_works', 'sales_salesorderheadersalesreason') |
| staging | `stg_order_sales_reason` | sales_order_id, sales_reason_id | `unique_combination` · Unicidade do grão composto | ERROR | — |
| staging | `stg_person` | person_id | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_person` | modelo | `same_row_count` · Preservação de quantidade de linhas | ERROR | compare_model=source('adventure_works', 'person_person') |
| staging | `stg_person` | person_id | `unique` · Unicidade da chave | ERROR | — |
| staging | `stg_product` | product_id | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_product` | modelo | `same_row_count` · Preservação de quantidade de linhas | ERROR | compare_model=source('adventure_works', 'production_product') |
| staging | `stg_product` | product_id | `unique` · Unicidade da chave | ERROR | — |
| staging | `stg_product` | modelo | `valid_source_casts` · Conversão sem perda | ERROR | raw_source=source('adventure_works', 'production_product'), invalid_conditions=['productsubcategoryid <> cast(productsubcategoryid as bigint)'] |
| staging | `stg_product_category` | product_category_id | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_product_category` | modelo | `same_row_count` · Preservação de quantidade de linhas | ERROR | compare_model=source('adventure_works', 'production_productcategory') |
| staging | `stg_product_category` | product_category_id | `unique` · Unicidade da chave | ERROR | — |
| staging | `stg_product_subcategory` | product_category_id | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_product_subcategory` | product_subcategory_id | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_product_subcategory` | modelo | `same_row_count` · Preservação de quantidade de linhas | ERROR | compare_model=source('adventure_works', 'production_productsubcategory') |
| staging | `stg_product_subcategory` | product_subcategory_id | `unique` · Unicidade da chave | ERROR | — |
| staging | `stg_sales_order_detail` | product_id | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_sales_order_detail` | quantity | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_sales_order_detail` | sales_order_detail_id | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_sales_order_detail` | sales_order_id | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_sales_order_detail` | unit_price | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_sales_order_detail` | unit_price_discount | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_sales_order_detail` | modelo | `same_row_count` · Preservação de quantidade de linhas | ERROR | compare_model=source('adventure_works', 'sales_salesorderdetail') |
| staging | `stg_sales_order_detail` | sales_order_id, sales_order_detail_id | `unique_combination` · Unicidade do grão composto | ERROR | — |
| staging | `stg_sales_order_detail` | modelo | `valid_source_casts` · Conversão sem perda | ERROR | raw_source=source('adventure_works', 'sales_salesorderdetail'), invalid_conditions=['orderqty <> cast(orderqty as int)', 'unitprice <> cast(cast(unitprice as decimal(15, 4)) as double)', 'unitpricediscount <> cast(cast(unitpricediscount as decimal(10, 8)) as double)'] |
| staging | `stg_sales_order_header` | customer_id | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_sales_order_header` | online_order_flag | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_sales_order_header` | order_date | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_sales_order_header` | order_status_id | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_sales_order_header` | sales_order_id | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_sales_order_header` | ship_to_address_id | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_sales_order_header` | modelo | `same_row_count` · Preservação de quantidade de linhas | ERROR | compare_model=source('adventure_works', 'sales_salesorderheader') |
| staging | `stg_sales_order_header` | sales_order_id | `unique` · Unicidade da chave | ERROR | — |
| staging | `stg_sales_order_header` | modelo | `valid_source_casts` · Conversão sem perda | ERROR | raw_source=source('adventure_works', 'sales_salesorderheader'), invalid_conditions=['creditcardid <> cast(creditcardid as bigint)', "orderdate is not null and (try_cast(left(orderdate, 10) as date) is null or date_format(try_cast(left(orderdate, 10) as date), 'yyyy-MM-dd') <> left(orderdate, 10))"] |
| staging | `stg_sales_reason` | sales_reason_id | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_sales_reason` | modelo | `same_row_count` · Preservação de quantidade de linhas | ERROR | compare_model=source('adventure_works', 'sales_salesreason') |
| staging | `stg_sales_reason` | sales_reason_id | `unique` · Unicidade da chave | ERROR | — |
| staging | `stg_state_province` | country_code | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_state_province` | state_province_id | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_state_province` | modelo | `same_row_count` · Preservação de quantidade de linhas | ERROR | compare_model=source('adventure_works', 'person_stateprovince') |
| staging | `stg_state_province` | state_province_id | `unique` · Unicidade da chave | ERROR | — |
| staging | `stg_store` | store_id | `not_null` · Preenchimento obrigatório | ERROR | — |
| staging | `stg_store` | modelo | `same_row_count` · Preservação de quantidade de linhas | ERROR | compare_model=source('adventure_works', 'sales_store') |
| staging | `stg_store` | store_id | `unique` · Unicidade da chave | ERROR | — |

## Testes singulares

Os testes abaixo verificam contratos de negócio e retornam apenas ocorrências de falha.

### assert_gross_revenue_2011.sql

Faturamento auditado agregado a centavos em 2011.

```sql
{{ config(tags=['gold']) }}

with gross_2011 as (
    select
        count(*) as item_count,
        sum(gross_revenue) as gross_revenue
    from {{ ref('fct_sales') }}
    where order_date >= date '2011-01-01' and order_date < date '2012-01-01'
)

select
    item_count,
    gross_revenue
from gross_2011
where
    item_count = 0
    or gross_revenue is null
    or round(gross_revenue, 2) <> 12646112.16
```

### assert_annual_sales_reference.sql

Referência anual e preservação exata de valores antes e após joins dimensionais.

```sql
with expected as (
    select
        sales_year,
        orders,
        units,
        gross,
        discounts,
        net
    from
        values
        (2011, 1607, 12888, 12646112.16, 4439.95, 12641672.21),
        (2012, 3915, 68579, 33710896.94, 186595.61, 33524301.32),
        (2013, 14182, 131788, 43922050.71, 299571.66, 43622479.05),
        (2014, 11761, 61659, 20094829.50, 36900.69, 20057928.81)
            as annual (sales_year, orders, units, gross, discounts, net)
),

annual_sales as (
    select
        calendar.year as sales_year,
        count(*) as items,
        count(distinct sales.sales_order_id) as orders,
        sum(sales.quantity) as units,
        sum(sales.gross_revenue) as gross,
        sum(sales.discount_amount) as discounts,
        sum(sales.net_revenue) as net
    from {{ ref('fct_sales') }} as sales
    inner join {{ ref('dim_order') }} as orders on sales.fk_order = orders.sk_order
    inner join {{ ref('dim_product') }} as product on sales.fk_product = product.sk_product
    inner join {{ ref('dim_customer') }} as customer on sales.fk_customer = customer.sk_customer
    inner join {{ ref('dim_date') }} as calendar on sales.fk_date = calendar.sk_date
    inner join {{ ref('dim_geography') }} as geography on sales.fk_geography = geography.sk_geography
    inner join {{ ref('dim_credit_card') }} as card on sales.fk_credit_card = card.sk_credit_card
    inner join {{ ref('dim_order_status') }} as status on sales.fk_order_status = status.sk_order_status
    group by calendar.year
),

fact_totals as (
    select
        year(order_date) as sales_year,
        count(*) as items,
        sum(gross_revenue) as gross,
        sum(discount_amount) as discounts,
        sum(net_revenue) as net
    from {{ ref('fct_sales') }}
    group by year(order_date)
)

select
    expected.sales_year as expected_year,
    annual_sales.sales_year as actual_year,
    annual_sales.items,
    annual_sales.orders,
    annual_sales.units,
    annual_sales.gross,
    annual_sales.discounts,
    annual_sales.net
from expected
full outer join annual_sales on expected.sales_year = annual_sales.sales_year
left join fact_totals on annual_sales.sales_year = fact_totals.sales_year
where
    expected.sales_year is null
    or annual_sales.sales_year is null
    or not (annual_sales.items <=> fact_totals.items)
    or not (annual_sales.gross <=> fact_totals.gross)
    or not (annual_sales.discounts <=> fact_totals.discounts)
    or not (annual_sales.net <=> fact_totals.net)
    or annual_sales.orders <> expected.orders
    or annual_sales.units <> expected.units
    or not (round(annual_sales.gross, 2) <=> expected.gross)
    or not (round(annual_sales.discounts, 2) <=> expected.discounts)
    or not (round(annual_sales.net, 2) <=> expected.net)
```

### assert_bridge_reason_coverage.sql

Cobertura de motivos reais e sintéticos.

```sql
with source_counts as (
    select
        sales_order_id,
        count(*) as reason_count
    from {{ ref('stg_order_sales_reason') }}
    group by sales_order_id
),

bridge_counts as (
    select
        sales_order_id,
        count(*) as reason_count,
        sum(case when sales_reason_id = -1 then 1 else 0 end) as missing_count
    from {{ ref('bridge_sales_reason') }}
    group by sales_order_id
)

select
    orders.sales_order_id,
    source_counts.reason_count,
    bridge_counts.reason_count
from {{ ref('dim_order') }} as orders
left join source_counts on orders.sales_order_id = source_counts.sales_order_id
left join bridge_counts on orders.sales_order_id = bridge_counts.sales_order_id
where
    bridge_counts.sales_order_id is null
    or bridge_counts.reason_count <> coalesce(source_counts.reason_count, 1)
    or bridge_counts.missing_count <> case when source_counts.reason_count is null then 1 else 0 end
```

### assert_promotion_reference.sql

Produto líder, volume e pedidos de Promotion.

```sql
with promotion_orders as (
    select distinct bridge.fk_order
    from {{ ref('bridge_sales_reason') }} as bridge
    inner join {{ ref('dim_sales_reason') }} as reason
        on bridge.fk_sales_reason = reason.sk_sales_reason
    where lower(reason.reason_type) = 'promotion'
),

promotion_leader as (
    select
        product.product_id as entity_key,
        product.product_name as entity_name,
        sum(sales.quantity) as total
    from {{ ref('fct_sales') }} as sales
    inner join {{ ref('dim_product') }} as product on sales.fk_product = product.sk_product
    left semi join promotion_orders as orders on sales.fk_order = orders.fk_order
    group by product.product_id, product.product_name
    order by total desc, entity_key
    limit 1
)

select
    max(entity_key) as product_id,
    max(total) as units,
    (select count(*) from promotion_orders) as orders
from promotion_leader
having
    not (max(entity_key) <=> 870) or not (max(total) <=> 546)
    or (select count(*) from promotion_orders) <> 3515
```

### assert_sales_grain_and_totals.sql

Quantidades de itens e pedidos e três somas financeiras frente à Raw.

```sql
with source_lines as (
    select
        salesorderid as sales_order_id,
        orderqty as quantity,
        cast(orderqty as int) * cast(unitprice as decimal(15, 4)) as gross_revenue,
        cast(unitpricediscount as decimal(10, 8)) as discount_rate
    from {{ source('adventure_works', 'sales_salesorderdetail') }}
),

source_amounts as (
    select
        sales_order_id,
        quantity,
        gross_revenue,
        gross_revenue * discount_rate as discount_amount
    from source_lines
),

source_items as (
    select
        count(*) as item_count,
        count(distinct sales_order_id) as order_count,
        sum(quantity) as units,
        sum(gross_revenue) as gross_revenue,
        sum(discount_amount) as discount_amount,
        sum(gross_revenue - discount_amount) as net_revenue
    from source_amounts
),

source_orders as (
    select count(*) as order_count from {{ source('adventure_works', 'sales_salesorderheader') }}
),

fact_totals as (
    select
        count(*) as item_count,
        count(distinct sales_order_id) as order_count,
        sum(quantity) as units,
        sum(gross_revenue) as gross_revenue,
        sum(discount_amount) as discount_amount,
        sum(net_revenue) as net_revenue
    from {{ ref('fct_sales') }}
)

select
    fact_totals.item_count,
    fact_totals.order_count,
    fact_totals.units,
    fact_totals.gross_revenue,
    fact_totals.discount_amount,
    fact_totals.net_revenue,
    source_items.item_count as raw_item_count,
    source_orders.order_count as raw_order_count,
    source_items.gross_revenue as raw_gross_revenue,
    source_items.discount_amount as raw_discount_amount,
    source_items.net_revenue as raw_net_revenue
from fact_totals
cross join source_items
cross join source_orders
where
    fact_totals.item_count <> 121317
    or fact_totals.order_count <> 31465
    or fact_totals.item_count <> source_items.item_count
    or fact_totals.order_count <> source_items.order_count
    or fact_totals.order_count <> source_orders.order_count
    or not (fact_totals.units <=> source_items.units)
    or not (fact_totals.gross_revenue <=> source_items.gross_revenue)
    or not (fact_totals.discount_amount <=> source_items.discount_amount)
    or not (fact_totals.net_revenue <=> source_items.net_revenue)
```

### assert_valid_sale_items.sql

Preços e quantidades positivas, domínio de desconto e identidade das três métricas.

```sql
select
    sk_sales_item,
    quantity,
    unit_price,
    unit_price_discount,
    gross_revenue,
    discount_amount,
    net_revenue
from {{ ref('int_sales_order_items_enriched') }}
where
    quantity is null or quantity <= 0
    or unit_price is null or unit_price <= 0
    or unit_price_discount is null or unit_price_discount not between 0 and 1
    or gross_revenue < 0
    or discount_amount not between 0 and gross_revenue
    or net_revenue < 0
    or not (gross_revenue <=> quantity * unit_price)
    or not (discount_amount <=> gross_revenue * unit_price_discount)
    or not (net_revenue <=> gross_revenue - discount_amount)
```

## Validações executadas

| Comando | Resultado |
|---|---|
| `dbt debug`, `dbt parse`, `dbt compile` | Concluídos |
| `dbt run` | 30 modelos materializados |
| `dbt test --select source:*` | 48 aprovados, 1 advertência, zero falhas |
| `dbt test` | 169 aprovados, 1 advertência, zero falhas |
| `dbt test --select assert_gross_revenue_2011` | 1 aprovado |
| `dbt docs generate` | Catálogo gerado. 68 colunas descritas em 10 marts |
| `dbt show --select validate_sales` | Resultados abaixo |
| `sqlfluff lint models analyses tests` | 37 arquivos, zero violações |
| `python scripts/lint_macro_sql.py` | 29 instâncias de quatro macros, zero violações |
| pre-commit | YAML, espaços, fim de arquivo e chave privada aprovados. SQLFluff executado separadamente |
| `dbt test --select test_name:valid_source_casts` | Quatro testes aprovados após os ajustes de formatação do SQL gerado |

A única advertência corresponde à linha da Namíbia. A chave ausente é tratada antes da Gold.

## Reconciliação analítica

| Ano | Itens | Pedidos | Bruta USD | Descontos USD | Líquida USD |
|---|---:|---:|---:|---:|---:|
| 2011 | 5716 | 1607 | 12646112.16 | 4439.95 | 12641672.21 |
| 2012 | 21689 | 3915 | 33710896.94 | 186595.61 | 33524301.32 |
| 2013 | 56573 | 14182 | 43922050.71 | 299571.66 | 43622479.05 |
| 2014 | 37339 | 11761 | 20094829.50 | 36900.69 | 20057928.81 |

| Verificação | Resultado |
|---|---|
| product_leader | Mountain-200 Black, 38 · US$ 4400592.80 |
| customer_leader | Brakes and Gears · US$ 877107.19 |
| city_leader | Toronto / Ontario / Canada · US$ 4460477.68 |
| Promotion | 870 / Water Bottle - 30 oz. · 546 unidades, 3515 pedidos associados |
| Price e On Promotion | 19299 pedidos distintos, 49781 itens, US$ 14709651.67 brutos |

Os joins pelas novas SKs e FKs preservaram os totais anuais. Os subtotais por motivo podem se sobrepor. O ticket médio é calculado dinamicamente no contexto do visual.

## Pendências

O Git está em preparação local. O [plano de Git](git_delivery_plan.md) detalha os grupos de commits e a descrição de PR. O [guia Power BI](power_bi_model.md) apresenta as relações e as medidas para a etapa seguinte.

## Rankings completos pelas novas chaves

| Ranking | Posição | Chave ou localidade | Receita líquida USD |
|---|---:|---|---:|
| produto | 1 | 782 | 4400592.80 |
| produto | 2 | 783 | 4009494.76 |
| produto | 3 | 779 | 3693678.03 |
| produto | 4 | 780 | 3438478.86 |
| produto | 5 | 781 | 3434256.94 |
| produto | 6 | 784 | 3309673.22 |
| produto | 7 | 793 | 2516857.31 |
| produto | 8 | 794 | 2347655.95 |
| produto | 9 | 795 | 2012447.78 |
| produto | 10 | 753 | 1847818.63 |
| cliente | 1 | 29818 | 877107.19 |
| cliente | 2 | 29715 | 853849.18 |
| cliente | 3 | 29722 | 841908.77 |
| cliente | 4 | 30117 | 816755.58 |
| cliente | 5 | 29614 | 799277.90 |
| cliente | 6 | 29639 | 787773.04 |
| cliente | 7 | 29701 | 746317.53 |
| cliente | 8 | 29617 | 740985.83 |
| cliente | 9 | 29994 | 730798.71 |
| cliente | 10 | 29646 | 727272.65 |
| cidade | 1 | Toronto / Ontario / Canada | 4460477.68 |
| cidade | 2 | London / England / United Kingdom | 2738540.21 |
| cidade | 3 | Paris / Seine (Paris) / France | 1991775.21 |
| cidade | 4 | Seattle / Washington / United States | 1569985.41 |
| cidade | 5 | Burnaby / British Columbia / Canada | 1333731.23 |
