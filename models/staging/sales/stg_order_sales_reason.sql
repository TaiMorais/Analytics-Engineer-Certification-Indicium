select
    cast(salesorderid as bigint) as sales_order_id,
    cast(salesreasonid as bigint) as sales_reason_id
from {{ source('adventure_works', 'sales_salesorderheadersalesreason') }}
