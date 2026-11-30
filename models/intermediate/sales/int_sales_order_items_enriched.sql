with priced_items as (
    select
        sales_order_id,
        sales_order_detail_id,
        product_id,
        quantity,
        unit_price,
        unit_price_discount,
        quantity * unit_price as gross_revenue
    from {{ ref('stg_sales_order_detail') }}
),

discounted_items as (
    select
        sales_order_id,
        sales_order_detail_id,
        product_id,
        quantity,
        unit_price,
        unit_price_discount,
        gross_revenue,
        gross_revenue * unit_price_discount as discount_amount
    from priced_items
)

select
    {{ surrogate_key('items.sales_order_id', 'items.sales_order_detail_id') }} as sk_sales_item,
    items.sales_order_id,
    items.sales_order_detail_id,
    items.product_id,
    orders.customer_id,
    orders.order_date,
    orders.ship_to_address_id,
    coalesce(orders.credit_card_id, cast(-1 as bigint)) as credit_card_id,
    orders.order_status_id,
    orders.online_order_flag,
    items.quantity,
    items.unit_price,
    items.unit_price_discount,
    items.gross_revenue,
    items.discount_amount,
    items.gross_revenue - items.discount_amount as net_revenue
from discounted_items as items
left join {{ ref('stg_sales_order_header') }} as orders
    on items.sales_order_id = orders.sales_order_id
