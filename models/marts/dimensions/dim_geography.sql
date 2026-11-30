select
    {{ surrogate_key('ship_to_address_id') }} as sk_geography,
    ship_to_address_id,
    city,
    state_province_id,
    state_name,
    country_code,
    country_name,
    city_label
from {{ ref('int_geography_enriched') }}
