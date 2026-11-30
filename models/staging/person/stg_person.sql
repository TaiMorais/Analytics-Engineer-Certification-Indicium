select
    cast(businessentityid as bigint) as person_id,
    trim(firstname) as first_name,
    trim(middlename) as middle_name,
    trim(lastname) as last_name
from {{ source('adventure_works', 'person_person') }}
