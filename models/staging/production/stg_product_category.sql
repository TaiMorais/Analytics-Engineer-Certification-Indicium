select
    cast(productcategoryid as bigint) as product_category_id,
    trim(name) as product_category_name
from {{ source('adventure_works', 'production_productcategory') }}
