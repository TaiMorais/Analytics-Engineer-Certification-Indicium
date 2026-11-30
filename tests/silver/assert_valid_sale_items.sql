select
    sk_sales_item,
    quantity,
    unit_price,
    unit_price_discount,
    gross_revenue,
    discount_amount,
    net_revenue
from {{ ref('int_sales_order_items_enriched') }}
where
    quantity is null or quantity <= 0
    or unit_price is null or unit_price <= 0
    or unit_price_discount is null or unit_price_discount not between 0 and 1
    or gross_revenue < 0
    or discount_amount not between 0 and gross_revenue
    or net_revenue < 0
    or not (gross_revenue <=> quantity * unit_price)
    or not (discount_amount <=> gross_revenue * unit_price_discount)
    or not (net_revenue <=> gross_revenue - discount_amount)
