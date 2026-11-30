select
    cast(salesorderid as bigint) as sales_order_id,
    cast(left(orderdate, 10) as date) as order_date,
    cast(customerid as bigint) as customer_id,
    cast(shiptoaddressid as bigint) as ship_to_address_id,
    cast(creditcardid as bigint) as credit_card_id,
    cast(status as int) as order_status_id,
    cast(onlineorderflag as boolean) as online_order_flag
from {{ source('adventure_works', 'sales_salesorderheader') }}
