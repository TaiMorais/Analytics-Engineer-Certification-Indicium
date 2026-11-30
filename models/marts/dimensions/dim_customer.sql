select
    {{ surrogate_key('customer_id') }} as sk_customer,
    customer_id,
    customer_type,
    customer_name
from {{ ref('int_customers_enriched') }}
