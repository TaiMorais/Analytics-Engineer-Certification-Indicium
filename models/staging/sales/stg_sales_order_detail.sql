select
    cast(salesorderid as bigint) as sales_order_id,
    cast(salesorderdetailid as bigint) as sales_order_detail_id,
    cast(productid as bigint) as product_id,
    cast(orderqty as int) as quantity,
    cast(unitprice as decimal(15, 4)) as unit_price,
    cast(unitpricediscount as decimal(10, 8)) as unit_price_discount
from {{ source('adventure_works', 'sales_salesorderdetail') }}
