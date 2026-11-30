select
    cast(productsubcategoryid as bigint) as product_subcategory_id,
    cast(productcategoryid as bigint) as product_category_id,
    trim(name) as product_subcategory_name
from {{ source('adventure_works', 'production_productsubcategory') }}
