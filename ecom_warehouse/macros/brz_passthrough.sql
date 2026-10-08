{% macro brz_passthrough(source_name, table_name) %}

{%- set source_relation = source(source_name, table_name) -%}

{%- set column_names = [] -%}
{%- if execute -%}
    {%- set source_id = 'source.' ~ project_name ~ '.' ~ source_name ~ '.' ~ table_name -%}
    {%- set source_node = graph.sources.get(source_id) -%}
    {%- if source_node is none -%}
        {{ exceptions.raise_compiler_error("No source node found for: " ~ source_id) }}
    {%- endif -%}
    {%- set column_names = source_node.columns.keys() | list -%}
{%- endif -%}

with

source as (
    select * from {{ source_relation }}
),

final as (
    select
        {%- for column_name in column_names %}
        {{adapter.quote(column_name)}}{{ "," if not loop.last }}
        {%- endfor %}
    from source
)

select * from final

{% endmacro %}