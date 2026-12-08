{% macro revenue() -%}
{{ to_amount('coalesce(sum(line_total_amount), 0)') }}
{%- endmacro %}