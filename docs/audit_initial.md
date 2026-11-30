# Auditoria da implementação anterior à reorganização

## Árvore inicial

```text
.
├── analyses/
│   └── validate_sales.sql
├── docs/
│   ├── business_rules.md
│   ├── dimensional_model.md
│   └── power_bi_model.md
├── macros/
│   └── unique_combination.sql
├── models/
│   ├── marts/
│   │   ├── dimensions/
│   │   │   ├── dim_credit_card.sql
│   │   │   ├── dim_customer.sql
│   │   │   ├── dim_date.sql
│   │   │   ├── dim_geography.sql
│   │   │   ├── dim_order.sql
│   │   │   ├── dim_order_status.sql
│   │   │   ├── dim_product.sql
│   │   │   └── dim_sales_reason.sql
│   │   ├── facts/
│   │   │   ├── bridge_sales_reason.sql
│   │   │   └── fct_sales.sql
│   │   └── _marts.yml
│   └── staging/
│       ├── _sources.yml
│       ├── stg_address.sql
│       ├── stg_country_region.sql
│       ├── stg_credit_card.sql
│       ├── stg_customer.sql
│       ├── stg_order_sales_reason.sql
│       ├── stg_person.sql
│       ├── stg_product.sql
│       ├── stg_product_category.sql
│       ├── stg_product_subcategory.sql
│       ├── stg_sales_order_detail.sql
│       ├── stg_sales_order_header.sql
│       ├── stg_sales_reason.sql
│       ├── stg_state_province.sql
│       └── stg_store.sql
├── notebooks/
│   └── exploratory_data_analysis.ipynb
├── tests/
│   ├── assert_annual_sales_reference.sql
│   ├── assert_bridge_reason_coverage.sql
│   ├── assert_country_region_staging_keys.sql
│   ├── assert_gross_revenue_2011.sql
│   ├── assert_promotion_reference.sql
│   ├── assert_sales_grain_and_totals.sql
│   └── assert_valid_sale_items.sql
├── .gitignore
├── README.md
├── dbt_project.yml
└── requirements.txt
```

## Modelos, linhagem e tratamentos

### bridge_sales_reason

Dependências diretas — stg_order_sales_reason, dim_order.

Grão — pedido e motivo. Chave natural — `sales_order_id + sales_reason_id`. UNION ALL mantém as associações reais. LEFT ANTI JOIN identifica pedidos sem motivo para receber -1.

Tipos de saída — `sales_order_id` bigint, `sales_reason_id` bigint.

### dim_credit_card

Dependências diretas — stg_credit_card.

Grão — cartão. Chave natural — `credit_card_id`. Adiciona o cartão sintético -1 por UNION ALL.

Tipos de saída — `credit_card_id` bigint, `card_type` string.

### dim_customer

Dependências diretas — stg_customer, stg_store, stg_person.

Grão — cliente. Chave natural — `customer_id`. LEFT JOIN de pessoa e loja. CASE classifica pela loja, NULLIF converte strings vazias, CONCAT_WS combina nomes e COALESCE aplica o fallback Cliente + ID convertido a STRING.

Tipos de saída — `customer_id` bigint, `customer_type` string, `customer_name` string.

### dim_date

Dependências diretas — stg_sales_order_header.

Grão — dia. Chave natural — `date_day`. MIN/MAX de order_date, SEQUENCE e EXPLODE criam os dias. YEAR, QUARTER, MONTH, ELEMENT_AT/ARRAY, DATE_FORMAT, DAYOFMONTH e WEEKDAY geram os atributos.

Tipos de saída — `date_day` date, `year` integer, `quarter` integer, `month` integer, `month_name` string, `year_month` string, `day_of_month` integer, `day_of_week` integer.

### dim_geography

Dependências diretas — stg_address, stg_state_province, stg_country_region.

Grão — endereço. Chave natural — `ship_to_address_id`. LEFT JOIN de endereço, estado e país. CONCAT_WS compõe city_label a partir de cidade, estado e país.

Tipos de saída — `ship_to_address_id` bigint, `city` string, `state_province_id` bigint, `state_name` string, `country_code` string, `country_name` string, `city_label` string.

### dim_order

Dependências diretas — stg_sales_order_header.

Grão — pedido. Chave natural — `sales_order_id`. Projeta a chave do cabeçalho de pedido.

Tipos de saída — `sales_order_id` bigint.

### dim_order_status

Dependências diretas — mapeamento estático.

Grão — status. Chave natural — `order_status_id`. VALUES mapeia os seis códigos oficiais para descrições em português.

Tipos de saída — `order_status_id` integer, `order_status_name` string.

### dim_product

Dependências diretas — stg_product, stg_product_subcategory, stg_product_category.

Grão — produto. Chave natural — `product_id`. LEFT JOIN de produto, subcategoria e categoria preserva produtos sem classificação.

Tipos de saída — `product_id` bigint, `product_name` string, `product_number` string, `product_subcategory_id` bigint, `product_subcategory_name` string, `product_category_id` bigint, `product_category_name` string.

### dim_sales_reason

Dependências diretas — stg_sales_reason.

Grão — motivo. Chave natural — `sales_reason_id`. Adiciona o motivo sintético -1 por UNION ALL.

Tipos de saída — `sales_reason_id` bigint, `reason_name` string, `reason_type` string.

### fct_sales

Dependências diretas — stg_sales_order_detail, stg_sales_order_header.

Grão — item do pedido. Chave natural — `sales_order_id + sales_order_detail_id`. LEFT JOIN de item e cabeçalho, COALESCE aplica -1 ao cartão ausente, SHA2/CONCAT_WS/CAST geram a chave. Calcula receita bruta, desconto e receita líquida em DECIMAL sem arredondar por item.

Tipos de saída — `sales_item_key` string, `sales_order_id` bigint, `sales_order_detail_id` bigint, `product_id` bigint, `customer_id` bigint, `order_date` date, `ship_to_address_id` bigint, `credit_card_id` bigint, `order_status_id` integer, `online_order_flag` boolean, `quantity` integer, `unit_price` decimal(15,4), `unit_price_discount` decimal(10,8), `gross_revenue` decimal(26,4), `discount_amount` decimal(37,12), `net_revenue` decimal(38,12).

### stg_address

Dependências diretas — person_address.

Finalidade — projetar e padronizar a entidade de origem. Grão — endereço.

| Campo de origem | Tipo original | Transformação e campo resultante | Tipo final |
|---|---|---|---|
| `addressid` | bigint | `cast(addressid as bigint) as ship_to_address_id` | bigint |
| `city` | string | `trim(city) as city` | string |
| `stateprovinceid` | bigint | `cast(stateprovinceid as bigint) as state_province_id` | bigint |

### stg_country_region

Dependências diretas — person_countryregion.

Finalidade — projetar e padronizar a entidade de origem. Grão — país ou região.

| Campo de origem | Tipo original | Transformação e campo resultante | Tipo final |
|---|---|---|---|
| `countryregioncode` | string | `trim(countryregioncode) as country_code` | string |
| `name` | string | `trim(name) as country_name` | string |

A linha com chave nula era filtrada nesta view.

### stg_credit_card

Dependências diretas — sales_creditcard.

Finalidade — projetar e padronizar a entidade de origem. Grão — cartão.

| Campo de origem | Tipo original | Transformação e campo resultante | Tipo final |
|---|---|---|---|
| `creditcardid` | bigint | `cast(creditcardid as bigint) as credit_card_id` | bigint |
| `cardtype` | string | `trim(cardtype) as card_type` | string |

### stg_customer

Dependências diretas — sales_customer.

Finalidade — projetar e padronizar a entidade de origem. Grão — cliente.

| Campo de origem | Tipo original | Transformação e campo resultante | Tipo final |
|---|---|---|---|
| `customerid` | bigint | `cast(customerid as bigint) as customer_id` | bigint |
| `personid` | double | `cast(personid as bigint) as person_id` | bigint |
| `storeid` | double | `cast(storeid as bigint) as store_id` | bigint |

### stg_order_sales_reason

Dependências diretas — sales_salesorderheadersalesreason.

Finalidade — projetar e padronizar a entidade de origem. Grão — pedido e motivo.

| Campo de origem | Tipo original | Transformação e campo resultante | Tipo final |
|---|---|---|---|
| `salesorderid` | bigint | `cast(salesorderid as bigint) as sales_order_id` | bigint |
| `salesreasonid` | bigint | `cast(salesreasonid as bigint) as sales_reason_id` | bigint |

### stg_person

Dependências diretas — person_person.

Finalidade — projetar e padronizar a entidade de origem. Grão — pessoa.

| Campo de origem | Tipo original | Transformação e campo resultante | Tipo final |
|---|---|---|---|
| `businessentityid` | bigint | `cast(businessentityid as bigint) as person_id` | bigint |
| `firstname` | string | `trim(firstname) as first_name` | string |
| `middlename` | string | `trim(middlename) as middle_name` | string |
| `lastname` | string | `trim(lastname) as last_name` | string |

### stg_product

Dependências diretas — production_product.

Finalidade — projetar e padronizar a entidade de origem. Grão — produto.

| Campo de origem | Tipo original | Transformação e campo resultante | Tipo final |
|---|---|---|---|
| `productid` | bigint | `cast(productid as bigint) as product_id` | bigint |
| `name` | string | `trim(name) as product_name` | string |
| `productnumber` | string | `trim(productnumber) as product_number` | string |
| `productsubcategoryid` | double | `cast(productsubcategoryid as bigint) as product_subcategory_id` | bigint |

### stg_product_category

Dependências diretas — production_productcategory.

Finalidade — projetar e padronizar a entidade de origem. Grão — categoria.

| Campo de origem | Tipo original | Transformação e campo resultante | Tipo final |
|---|---|---|---|
| `productcategoryid` | bigint | `cast(productcategoryid as bigint) as product_category_id` | bigint |
| `name` | string | `trim(name) as product_category_name` | string |

### stg_product_subcategory

Dependências diretas — production_productsubcategory.

Finalidade — projetar e padronizar a entidade de origem. Grão — subcategoria.

| Campo de origem | Tipo original | Transformação e campo resultante | Tipo final |
|---|---|---|---|
| `productsubcategoryid` | bigint | `cast(productsubcategoryid as bigint) as product_subcategory_id` | bigint |
| `productcategoryid` | bigint | `cast(productcategoryid as bigint) as product_category_id` | bigint |
| `name` | string | `trim(name) as product_subcategory_name` | string |

### stg_sales_order_detail

Dependências diretas — sales_salesorderdetail.

Finalidade — projetar e padronizar a entidade de origem. Grão — item de pedido.

| Campo de origem | Tipo original | Transformação e campo resultante | Tipo final |
|---|---|---|---|
| `salesorderid` | bigint | `cast(salesorderid as bigint) as sales_order_id` | bigint |
| `salesorderdetailid` | bigint | `cast(salesorderdetailid as bigint) as sales_order_detail_id` | bigint |
| `productid` | bigint | `cast(productid as bigint) as product_id` | bigint |
| `orderqty` | bigint | `cast(orderqty as int) as quantity` | integer |
| `unitprice` | double | `cast(unitprice as decimal(15,4)) as unit_price` | decimal(15,4) |
| `unitpricediscount` | double | `cast(unitpricediscount as decimal(10,8)) as unit_price_discount` | decimal(10,8) |

### stg_sales_order_header

Dependências diretas — sales_salesorderheader.

Finalidade — projetar e padronizar a entidade de origem. Grão — pedido.

| Campo de origem | Tipo original | Transformação e campo resultante | Tipo final |
|---|---|---|---|
| `salesorderid` | bigint | `cast(salesorderid as bigint) as sales_order_id` | bigint |
| `orderdate` | string | `cast(left(orderdate, 10) as date) as order_date` | date |
| `customerid` | bigint | `cast(customerid as bigint) as customer_id` | bigint |
| `shiptoaddressid` | bigint | `cast(shiptoaddressid as bigint) as ship_to_address_id` | bigint |
| `creditcardid` | double | `cast(creditcardid as bigint) as credit_card_id` | bigint |
| `status` | bigint | `cast(status as int) as order_status_id` | integer |
| `onlineorderflag` | boolean | `cast(onlineorderflag as boolean) as online_order_flag` | boolean |

### stg_sales_reason

Dependências diretas — sales_salesreason.

Finalidade — projetar e padronizar a entidade de origem. Grão — motivo de venda.

| Campo de origem | Tipo original | Transformação e campo resultante | Tipo final |
|---|---|---|---|
| `salesreasonid` | bigint | `cast(salesreasonid as bigint) as sales_reason_id` | bigint |
| `name` | string | `trim(name) as reason_name` | string |
| `reasontype` | string | `trim(reasontype) as reason_type` | string |

### stg_state_province

Dependências diretas — person_stateprovince.

Finalidade — projetar e padronizar a entidade de origem. Grão — estado ou província.

| Campo de origem | Tipo original | Transformação e campo resultante | Tipo final |
|---|---|---|---|
| `stateprovinceid` | bigint | `cast(stateprovinceid as bigint) as state_province_id` | bigint |
| `name` | string | `trim(name) as state_name` | string |
| `countryregioncode` | string | `trim(countryregioncode) as country_code` | string |

### stg_store

Dependências diretas — sales_store.

Finalidade — projetar e padronizar a entidade de origem. Grão — loja.

| Campo de origem | Tipo original | Transformação e campo resultante | Tipo final |
|---|---|---|---|
| `businessentityid` | bigint | `cast(businessentityid as bigint) as store_id` | bigint |
| `name` | string | `trim(name) as store_name` | string |

Os modelos anteriores não usavam TRY_CAST nem deduplicação. Os DISTINCT na análise e no teste de promoção formam conjuntos de pedidos ou contam pedidos distintos.

## Testes genéricos iniciais

| Camada | Modelo ou fonte | Coluna(s) | Teste | Severidade | Argumentos |
|---|---|---|---|---|---|
| Gold anterior | `get_where_subquery(ref('dim_customer'))` | customer_type | accepted_values | ERROR | values=['Corporativo', 'Individual'] |
| Gold anterior | `get_where_subquery(ref('dim_order_status'))` | order_status_id | accepted_values | ERROR | values=[1, 2, 3, 4, 5, 6], quote=False |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | order_status_id | accepted_values | ERROR | values=[1, 2, 3, 4, 5, 6], quote=False |
| Gold anterior | `get_where_subquery(ref('bridge_sales_reason'))` | sales_order_id | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('bridge_sales_reason'))` | sales_reason_id | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_credit_card'))` | card_type | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_credit_card'))` | credit_card_id | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_customer'))` | customer_id | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_customer'))` | customer_name | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_customer'))` | customer_type | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_date'))` | date_day | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_date'))` | day_of_month | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_date'))` | day_of_week | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_date'))` | month | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_date'))` | month_name | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_date'))` | quarter | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_date'))` | year | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_date'))` | year_month | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_geography'))` | city | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_geography'))` | city_label | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_geography'))` | country_code | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_geography'))` | country_name | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_geography'))` | ship_to_address_id | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_geography'))` | state_name | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_geography'))` | state_province_id | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_order'))` | sales_order_id | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_order_status'))` | order_status_id | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_order_status'))` | order_status_name | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_product'))` | product_id | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_product'))` | product_name | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_product'))` | product_number | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_sales_reason'))` | reason_name | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_sales_reason'))` | reason_type | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_sales_reason'))` | sales_reason_id | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | credit_card_id | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | customer_id | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | discount_amount | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | gross_revenue | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | net_revenue | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | online_order_flag | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | order_date | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | order_status_id | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | product_id | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | quantity | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | sales_item_key | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | sales_order_detail_id | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | sales_order_id | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | ship_to_address_id | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | unit_price | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | unit_price_discount | not_null | ERROR | — |
| Gold anterior | `get_where_subquery(ref('bridge_sales_reason'))` | sales_order_id | relationships | ERROR | to=ref('dim_order'), field=sales_order_id |
| Gold anterior | `get_where_subquery(ref('bridge_sales_reason'))` | sales_reason_id | relationships | ERROR | to=ref('dim_sales_reason'), field=sales_reason_id |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | credit_card_id | relationships | ERROR | to=ref('dim_credit_card'), field=credit_card_id |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | customer_id | relationships | ERROR | to=ref('dim_customer'), field=customer_id |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | order_date | relationships | ERROR | to=ref('dim_date'), field=date_day |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | order_status_id | relationships | ERROR | to=ref('dim_order_status'), field=order_status_id |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | product_id | relationships | ERROR | to=ref('dim_product'), field=product_id |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | sales_order_id | relationships | ERROR | to=ref('dim_order'), field=sales_order_id |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | ship_to_address_id | relationships | ERROR | to=ref('dim_geography'), field=ship_to_address_id |
| Gold anterior | `get_where_subquery(ref('bridge_sales_reason'))` | sales_order_id, sales_reason_id | unique_combination | ERROR | — |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | sales_order_id, sales_order_detail_id | unique_combination | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_credit_card'))` | credit_card_id | unique | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_customer'))` | customer_id | unique | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_date'))` | date_day | unique | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_geography'))` | ship_to_address_id | unique | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_order'))` | sales_order_id | unique | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_order_status'))` | order_status_id | unique | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_product'))` | product_id | unique | ERROR | — |
| Gold anterior | `get_where_subquery(ref('dim_sales_reason'))` | sales_reason_id | unique | ERROR | — |
| Gold anterior | `get_where_subquery(ref('fct_sales'))` | sales_item_key | unique | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'person_address'))` | addressid | not_null | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'person_countryregion'))` | countryregioncode | not_null | warn | — |
| Raw | `get_where_subquery(source('adventure_works', 'person_person'))` | businessentityid | not_null | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'person_stateprovince'))` | stateprovinceid | not_null | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'production_product'))` | productid | not_null | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'production_productcategory'))` | productcategoryid | not_null | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'production_productsubcategory'))` | productsubcategoryid | not_null | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'sales_creditcard'))` | creditcardid | not_null | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'sales_customer'))` | customerid | not_null | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'sales_salesorderdetail'))` | salesorderdetailid | not_null | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'sales_salesorderdetail'))` | salesorderid | not_null | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'sales_salesorderheader'))` | salesorderid | not_null | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'sales_salesorderheadersalesreason'))` | salesorderid | not_null | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'sales_salesorderheadersalesreason'))` | salesreasonid | not_null | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'sales_salesreason'))` | salesreasonid | not_null | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'sales_store'))` | businessentityid | not_null | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'person_address'))` | addressid | unique | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'person_countryregion'))` | countryregioncode | unique | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'person_person'))` | businessentityid | unique | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'person_stateprovince'))` | stateprovinceid | unique | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'production_product'))` | productid | unique | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'production_productcategory'))` | productcategoryid | unique | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'production_productsubcategory'))` | productsubcategoryid | unique | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'sales_creditcard'))` | creditcardid | unique | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'sales_customer'))` | customerid | unique | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'sales_salesorderheader'))` | salesorderid | unique | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'sales_salesreason'))` | salesreasonid | unique | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'sales_store'))` | businessentityid | unique | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'sales_salesorderdetail'))` | salesorderid, salesorderdetailid | unique_combination | ERROR | — |
| Raw | `get_where_subquery(source('adventure_works', 'sales_salesorderheadersalesreason'))` | salesorderid, salesreasonid | unique_combination | ERROR | — |

## SQL integral dos sete testes singulares iniciais

### assert_annual_sales_reference.sql

```sql
with expected as (
    select sales_year, orders, units, gross, discounts, net
    from values
        (2011, 1607, 12888, 12646112.16, 4439.95, 12641672.21),
        (2012, 3915, 68579, 33710896.94, 186595.61, 33524301.32),
        (2013, 14182, 131788, 43922050.71, 299571.66, 43622479.05),
        (2014, 11761, 61659, 20094829.50, 36900.69, 20057928.81)
    as annual(sales_year, orders, units, gross, discounts, net)
),
annual_sales as (
    select calendar.year as sales_year, count(*) as items, count(distinct sales.sales_order_id) as orders,
           sum(sales.quantity) as units, sum(sales.gross_revenue) as gross,
           sum(sales.discount_amount) as discounts, sum(sales.net_revenue) as net
    from {{ ref('fct_sales') }} as sales
    inner join {{ ref('dim_order') }} as orders on sales.sales_order_id = orders.sales_order_id
    inner join {{ ref('dim_product') }} as product on sales.product_id = product.product_id
    inner join {{ ref('dim_customer') }} as customer on sales.customer_id = customer.customer_id
    inner join {{ ref('dim_date') }} as calendar on sales.order_date = calendar.date_day
    inner join {{ ref('dim_geography') }} as geography on sales.ship_to_address_id = geography.ship_to_address_id
    inner join {{ ref('dim_credit_card') }} as card on sales.credit_card_id = card.credit_card_id
    inner join {{ ref('dim_order_status') }} as status on sales.order_status_id = status.order_status_id
    group by calendar.year
),
fact_counts as (
    select year(order_date) as sales_year, count(*) as items
    from {{ ref('fct_sales') }}
    group by year(order_date)
)
select e.sales_year as expected_year, a.sales_year as actual_year,
       a.items, a.orders, a.units, a.gross, a.discounts, a.net
from expected as e
full outer join annual_sales as a on e.sales_year = a.sales_year
left join fact_counts as f on a.sales_year = f.sales_year
where e.sales_year is null or a.sales_year is null or not (a.items <=> f.items)
    or a.orders <> e.orders or a.units <> e.units
    or not (round(a.gross, 2) <=> e.gross)
    or not (round(a.discounts, 2) <=> e.discounts)
    or not (round(a.net, 2) <=> e.net)
```

### assert_bridge_reason_coverage.sql

```sql
with source_counts as (
    select sales_order_id, count(*) as reason_count
    from {{ ref('stg_order_sales_reason') }}
    group by sales_order_id
),
bridge_counts as (
    select sales_order_id, count(*) as reason_count,
           sum(case when sales_reason_id = -1 then 1 else 0 end) as missing_count
    from {{ ref('bridge_sales_reason') }}
    group by sales_order_id
)
select orders.sales_order_id, source_counts.reason_count, bridge_counts.reason_count
from {{ ref('dim_order') }} as orders
left join source_counts on orders.sales_order_id = source_counts.sales_order_id
left join bridge_counts on orders.sales_order_id = bridge_counts.sales_order_id
where bridge_counts.sales_order_id is null
    or bridge_counts.reason_count <> coalesce(source_counts.reason_count, 1)
    or bridge_counts.missing_count <> case when source_counts.reason_count is null then 1 else 0 end
```

### assert_country_region_staging_keys.sql

```sql
select country_code, count(*) as row_count
from {{ ref('stg_country_region') }}
group by country_code
having country_code is null or count(*) > 1
```

### assert_gross_revenue_2011.sql

```sql
with gross_2011 as (
    select count(*) as item_count, sum(gross_revenue) as gross_revenue
    from {{ ref('fct_sales') }}
    where order_date >= date '2011-01-01' and order_date < date '2012-01-01'
)
select item_count, gross_revenue
from gross_2011
where item_count = 0
    or gross_revenue is null
    or abs(gross_revenue - 12646112.16) > 0.01
```

### assert_promotion_reference.sql

```sql
with promotion_orders as (
    select distinct bridge.sales_order_id
    from {{ ref('bridge_sales_reason') }} as bridge
    inner join {{ ref('dim_sales_reason') }} as reason
        on bridge.sales_reason_id = reason.sales_reason_id
    where lower(reason.reason_type) = 'promotion'
),
promotion_leader as (
    select
        product.product_id as entity_key,
        product.product_name as entity_name,
        sum(sales.quantity) as total
    from {{ ref('fct_sales') }} as sales
    inner join {{ ref('dim_product') }} as product on sales.product_id = product.product_id
    left semi join promotion_orders as orders on sales.sales_order_id = orders.sales_order_id
    group by product.product_id, product.product_name
    order by total desc, entity_key
    limit 1
)
select max(entity_key) as product_id, max(total) as units,
       (select count(*) from promotion_orders) as orders
from promotion_leader
having not (max(entity_key) <=> 870) or not (max(total) <=> 546)
    or (select count(*) from promotion_orders) <> 3515
```

### assert_sales_grain_and_totals.sql

```sql
with source_items as (
    select count(*) as item_count, count(distinct sales_order_id) as item_order_count,
           sum(quantity) as units, sum(quantity * unit_price) as gross_revenue
    from {{ ref('stg_sales_order_detail') }}
),
source_orders as (
    select count(*) as order_count from {{ ref('stg_sales_order_header') }}
),
fact_totals as (
    select count(*) as item_count, count(distinct sales_order_id) as order_count,
           sum(quantity) as units, sum(gross_revenue) as gross_revenue
    from {{ ref('fct_sales') }}
)
select f.item_count, f.order_count, f.units, f.gross_revenue,
       i.item_count as source_item_count, o.order_count as source_order_count
from fact_totals as f
cross join source_items as i
cross join source_orders as o
where f.item_count <> 121317 or f.order_count <> 31465
    or f.item_count <> i.item_count or f.order_count <> i.item_order_count
    or f.order_count <> o.order_count or f.units <> i.units
    or not (f.gross_revenue <=> i.gross_revenue)
```

### assert_valid_sale_items.sql

```sql
select sales_item_key, quantity, unit_price, unit_price_discount,
       gross_revenue, discount_amount, net_revenue
from {{ ref('fct_sales') }}
where quantity <= 0
    or unit_price < 0
    or unit_price_discount not between 0 and 1
    or gross_revenue < 0
    or discount_amount not between 0 and gross_revenue
    or net_revenue < 0
    or gross_revenue <> quantity * unit_price
    or discount_amount <> gross_revenue * unit_price_discount
    or net_revenue <> gross_revenue - discount_amount
```
