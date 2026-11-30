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
