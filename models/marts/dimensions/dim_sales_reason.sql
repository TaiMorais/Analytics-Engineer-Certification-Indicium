with available_reasons as (
    select
        sales_reason_id,
        reason_name,
        reason_type
    from {{ ref('stg_sales_reason') }}

    union all

    select
        cast(-1 as bigint),
        'Não informado',
        'Não informado'
)

select
    {{ surrogate_key('sales_reason_id') }} as sk_sales_reason,
    sales_reason_id,
    reason_name,
    reason_type
from available_reasons
