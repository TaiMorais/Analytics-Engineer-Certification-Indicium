select
    trim(countryregioncode) as country_code,
    trim(name) as country_name
from {{ source('adventure_works', 'person_countryregion') }}
