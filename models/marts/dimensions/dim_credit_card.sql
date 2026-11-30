with available_cards as (
    select
        credit_card_id,
        card_type
    from {{ ref('stg_credit_card') }}

    union all

    select
        cast(-1 as bigint),
        'Não informado'
)

select
    {{ surrogate_key('credit_card_id') }} as sk_credit_card,
    credit_card_id,
    card_type
from available_cards
