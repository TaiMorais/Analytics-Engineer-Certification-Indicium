{% test valid_source_casts(model, raw_source, invalid_conditions) %}
select count(*) as invalid_rows
from {{ raw_source }}
where
    ({{ invalid_conditions | join(')\n    or (') }})
having count(*) > 0
{% endtest %}
