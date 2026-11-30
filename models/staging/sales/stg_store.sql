select
    cast(businessentityid as bigint) as store_id,
    trim(name) as store_name
from {{ source('adventure_works', 'sales_store') }}
