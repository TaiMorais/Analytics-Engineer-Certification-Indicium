with order_bounds as (
    select
        min(order_date) as first_date,
        max(order_date) as last_date
    from {{ ref('stg_sales_order_header') }}
),

calendar_days as (
    select explode(sequence(first_date, last_date, interval 1 day)) as date_day
    from order_bounds
)

select
    cast(date_format(date_day, 'yyyyMMdd') as int) as sk_date,
    date_day,
    year(date_day) as year,
    quarter(date_day) as quarter,
    month(date_day) as month,
    element_at(
        array(
            'Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho',
            'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro'
        ),
        month(date_day)
    ) as month_name,
    date_format(date_day, 'yyyy-MM') as year_month,
    dayofmonth(date_day) as day_of_month,
    weekday(date_day) + 1 as day_of_week
from calendar_days
