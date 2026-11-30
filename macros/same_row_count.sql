{% test same_row_count(model, compare_model) %}
with observed as (
    select count(*) as row_count from {{ model }}
),

expected as (
    select count(*) as row_count from {{ compare_model }}
)

select
    observed.row_count as observed_count,
    expected.row_count as expected_count
from observed
cross join expected
where observed.row_count <> expected.row_count
{% endtest %}
