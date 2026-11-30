select
    cast(productid as bigint) as product_id,
    trim(name) as product_name,
    trim(productnumber) as product_number,
    cast(productsubcategoryid as bigint) as product_subcategory_id
from {{ source('adventure_works', 'production_product') }}
