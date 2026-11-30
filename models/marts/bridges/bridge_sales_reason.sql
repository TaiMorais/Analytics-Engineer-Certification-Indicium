select
    {{ surrogate_key('sales_order_id') }} as fk_order,
    {{ surrogate_key('sales_reason_id') }} as fk_sales_reason,
    sales_order_id,
    sales_reason_id
from {{ ref('int_sales_order_reasons') }}
