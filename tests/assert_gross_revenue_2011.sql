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
