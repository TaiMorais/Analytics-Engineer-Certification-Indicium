select
    country_code,
    country_name
from {{ ref('stg_country_region') }}
-- A origem contém uma linha de Namibia sem código e sem estados associados.
where country_code is not null
