select
    cast(salesreasonid as bigint) as sales_reason_id,
    trim(name) as reason_name,
    trim(reasontype) as reason_type
from {{ source('adventure_works', 'sales_salesreason') }}
