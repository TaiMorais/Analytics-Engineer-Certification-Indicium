select
    product.product_id,
    product.product_name,
    product.product_number,
    product.product_subcategory_id,
    subcategory.product_subcategory_name,
    subcategory.product_category_id,
    category.product_category_name
from {{ ref('stg_product') }} as product
left join {{ ref('stg_product_subcategory') }} as subcategory
    on product.product_subcategory_id = subcategory.product_subcategory_id
left join {{ ref('stg_product_category') }} as category
    on subcategory.product_category_id = category.product_category_id
