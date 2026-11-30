select
    {{ surrogate_key('sales_order_id') }} as sk_order,
    sales_order_id
from {{ ref('stg_sales_order_header') }}
