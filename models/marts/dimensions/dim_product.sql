select
    {{ surrogate_key('product_id') }} as sk_product,
    product_id,
    product_name,
    product_number,
    product_subcategory_id,
    product_subcategory_name,
    product_category_id,
    product_category_name
from {{ ref('int_products_enriched') }}
