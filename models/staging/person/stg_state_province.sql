select
    cast(stateprovinceid as bigint) as state_province_id,
    trim(name) as state_name,
    trim(countryregioncode) as country_code
from {{ source('adventure_works', 'person_stateprovince') }}
