select
    customer.customer_id,
    case when customer.store_id is not null then 'Corporativo' else 'Individual' end as customer_type,
    coalesce(
        case
            when customer.store_id is not null then nullif(store.store_name, '')
            else nullif(concat_ws(
                ' ', nullif(person.first_name, ''),
                nullif(person.middle_name, ''), nullif(person.last_name, '')
            ), '')
        end,
        concat('Cliente ', cast(customer.customer_id as string))
    ) as customer_name
from {{ ref('stg_customer') }} as customer
left join {{ ref('stg_store') }} as store on customer.store_id = store.store_id
left join {{ ref('stg_person') }} as person on customer.person_id = person.person_id
