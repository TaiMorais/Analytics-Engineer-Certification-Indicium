with annual_sales as (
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

promotion_orders as (
    select distinct bridge.fk_order
    from {{ ref('bridge_sales_reason') }} as bridge
    inner join {{ ref('dim_sales_reason') }} as reason
        on bridge.fk_sales_reason = reason.sk_sales_reason
    where lower(reason.reason_type) = 'promotion'
),

product_leader as (
    select
        product.product_id as entity_key,
        product.product_name as entity_name,
        sum(sales.net_revenue) as total
    from {{ ref('fct_sales') }} as sales
    inner join {{ ref('dim_product') }} as product on sales.fk_product = product.sk_product
    group by product.product_id, product.product_name
    order by total desc, entity_key
    limit 1
),

customer_leader as (
    select
        customer.customer_id as entity_key,
        customer.customer_name as entity_name,
        sum(sales.net_revenue) as total
    from {{ ref('fct_sales') }} as sales
    inner join {{ ref('dim_customer') }} as customer on sales.fk_customer = customer.sk_customer
    group by customer.customer_id, customer.customer_name
    order by total desc, entity_key
    limit 1
),

city_leader as (
    select
        geography.city_label as entity_key,
        geography.city_label as entity_name,
        sum(sales.net_revenue) as total
    from {{ ref('fct_sales') }} as sales
    inner join {{ ref('dim_geography') }} as geography on sales.fk_geography = geography.sk_geography
    group by geography.city_label
    order by total desc, entity_key
    limit 1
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
),

reason_orders as (
    -- Uma seleção de vários motivos equivale a uma união de pedidos.
    select distinct fk_order
    from {{ ref('bridge_sales_reason') }}
    where sales_reason_id in (1, 2)
),

multiple_reasons as (
    select
        count(*) as items,
        count(distinct sales.sales_order_id) as orders,
        sum(sales.quantity) as units,
        sum(sales.gross_revenue) as gross,
        sum(sales.discount_amount) as discounts,
        sum(sales.net_revenue) as net
    from {{ ref('fct_sales') }} as sales
    left semi join reason_orders as reasons on sales.fk_order = reasons.fk_order
)

select
    'annual' as validation,
    cast(sales_year as string) as reference,
    items,
    orders,
    units,
    round(gross, 2) as gross,
    round(discounts, 2) as discounts,
    round(net, 2) as net
from annual_sales
union all
select
    'product_leader',
    entity_name,
    null,
    null,
    null,
    null,
    null,
    round(total, 2)
from product_leader
union all
select
    'customer_leader',
    entity_name,
    null,
    null,
    null,
    null,
    null,
    round(total, 2)
from customer_leader
union all
select
    'city_leader',
    entity_name,
    null,
    null,
    null,
    null,
    null,
    round(total, 2)
from city_leader
union all
select
    'promotion_leader',
    concat(entity_key, ' / ', entity_name),
    null,
    (select count(*) from promotion_orders),
    total,
    null,
    null,
    null
from promotion_leader
union all
select
    'multiple_reasons',
    '1, 2',
    items,
    orders,
    units,
    round(gross, 2),
    round(discounts, 2),
    round(net, 2)
from multiple_reasons
order by validation, reference
