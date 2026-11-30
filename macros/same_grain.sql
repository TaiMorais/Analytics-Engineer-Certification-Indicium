{% test same_grain(model, compare_model, columns) %}
with missing_keys as (
    select
        {{ columns | join(',\n        ') }}
    from {{ compare_model }}
    except all
    select
        {{ columns | join(',\n        ') }}
    from {{ model }}
),

unexpected_keys as (
    select
        {{ columns | join(',\n        ') }}
    from {{ model }}
    except all
    select
        {{ columns | join(',\n        ') }}
    from {{ compare_model }}
)

select
    'missing' as issue,
    {{ columns | join(',\n    ') }}
from missing_keys

union all

select
    'unexpected' as issue,
    {{ columns | join(',\n    ') }}
from unexpected_keys
{% endtest %}
