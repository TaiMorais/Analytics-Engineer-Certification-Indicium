select
    cast(customerid as bigint) as customer_id,
    cast(personid as bigint) as person_id,
    cast(storeid as bigint) as store_id
from {{ source('adventure_works', 'sales_customer') }}
