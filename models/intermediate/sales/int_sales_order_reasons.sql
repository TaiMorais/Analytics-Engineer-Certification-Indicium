select
    sales_order_id,
    sales_reason_id
from {{ ref('stg_order_sales_reason') }}

union all

-- A categoria sintética cobre exclusivamente pedidos sem associação.
select
    orders.sales_order_id,
    cast(-1 as bigint) as sales_reason_id
from {{ ref('stg_sales_order_header') }} as orders
left anti join {{ ref('stg_order_sales_reason') }} as reasons
    on orders.sales_order_id = reasons.sales_order_id
