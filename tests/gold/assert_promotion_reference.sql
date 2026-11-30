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
