with expected as (
    select
        sales_year,
        orders,
        units,
        gross,
        discounts,
        net
    from
        values
        (2011, 1607, 12888, 12646112.16, 4439.95, 12641672.21),
        (2012, 3915, 68579, 33710896.94, 186595.61, 33524301.32),
        (2013, 14182, 131788, 43922050.71, 299571.66, 43622479.05),
        (2014, 11761, 61659, 20094829.50, 36900.69, 20057928.81)
            as annual (sales_year, orders, units, gross, discounts, net)
),

annual_sales as (
    select
        calendar.year as sales_year,
        count(*) as items,
        count(distinct sales.sales_order_id) as orders,
        sum(sales.quantity) as units,
        sum(sales.gross_revenue) as gross,
        sum(sales.discount_amount) as discounts,
        sum(sales.net_revenue) as net
    from {{ ref('fct_sales') }} as sales
    inner join {{ ref('dim_order') }} as orders on sales.fk_order = orders.sk_order
    inner join {{ ref('dim_product') }} as product on sales.fk_product = product.sk_product
    inner join {{ ref('dim_customer') }} as customer on sales.fk_customer = customer.sk_customer
    inner join {{ ref('dim_date') }} as calendar on sales.fk_date = calendar.sk_date
    inner join {{ ref('dim_geography') }} as geography on sales.fk_geography = geography.sk_geography
    inner join {{ ref('dim_credit_card') }} as card on sales.fk_credit_card = card.sk_credit_card
    inner join {{ ref('dim_order_status') }} as status on sales.fk_order_status = status.sk_order_status
    group by calendar.year
),

fact_totals as (
    select
        year(order_date) as sales_year,
        count(*) as items,
        sum(gross_revenue) as gross,
        sum(discount_amount) as discounts,
        sum(net_revenue) as net
    from {{ ref('fct_sales') }}
    group by year(order_date)
)

select
    expected.sales_year as expected_year,
    annual_sales.sales_year as actual_year,
    annual_sales.items,
    annual_sales.orders,
    annual_sales.units,
    annual_sales.gross,
    annual_sales.discounts,
    annual_sales.net
from expected
full outer join annual_sales on expected.sales_year = annual_sales.sales_year
left join fact_totals on annual_sales.sales_year = fact_totals.sales_year
where
    expected.sales_year is null
    or annual_sales.sales_year is null
    or not (annual_sales.items <=> fact_totals.items)
    or not (annual_sales.gross <=> fact_totals.gross)
    or not (annual_sales.discounts <=> fact_totals.discounts)
    or not (annual_sales.net <=> fact_totals.net)
    or annual_sales.orders <> expected.orders
    or annual_sales.units <> expected.units
    or not (round(annual_sales.gross, 2) <=> expected.gross)
    or not (round(annual_sales.discounts, 2) <=> expected.discounts)
    or not (round(annual_sales.net, 2) <=> expected.net)
