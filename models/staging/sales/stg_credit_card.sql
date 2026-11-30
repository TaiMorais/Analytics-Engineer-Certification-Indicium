select
    cast(creditcardid as bigint) as credit_card_id,
    trim(cardtype) as card_type
from {{ source('adventure_works', 'sales_creditcard') }}
