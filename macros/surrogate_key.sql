
{% macro surrogate_key(first_column, second_column=none) -%}
    {%- if second_column is none -%}
        sha2(cast({{ first_column }} as string), 256)
    {%- else -%}
        sha2(concat(cast({{ first_column }} as string), ':', cast({{ second_column }} as string)), 256)
    {%- endif -%}
{%- endmacro %}
