select
    address.ship_to_address_id,
    address.city,
    state.state_province_id,
    state.state_name,
    country.country_code,
    country.country_name,
    concat_ws(' / ', address.city, state.state_name, country.country_name) as city_label
from {{ ref('stg_address') }} as address
left join {{ ref('stg_state_province') }} as state
    on address.state_province_id = state.state_province_id
left join {{ ref('int_country_region_valid') }} as country
    on state.country_code = country.country_code
