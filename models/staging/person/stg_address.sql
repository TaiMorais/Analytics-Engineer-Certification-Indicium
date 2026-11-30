select
    cast(addressid as bigint) as ship_to_address_id,
    trim(city) as city,
    cast(stateprovinceid as bigint) as state_province_id
from {{ source('adventure_works', 'person_address') }}
