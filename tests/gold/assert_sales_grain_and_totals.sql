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
