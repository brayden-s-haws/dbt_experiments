{% macro to_amount(value) -%}
({{ value }})::numeric(12,2)
{%- endmacro %}