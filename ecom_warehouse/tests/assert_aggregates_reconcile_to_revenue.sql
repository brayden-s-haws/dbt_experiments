{% set revenue_models = ['agg_country_sales', 'agg_customer_lifetime', 'agg_monthly_genre_sales', 'agg_monthly_sales', 'agg_support_rep_book', 'agg_track_sales'] %}

with

invoice_lines as (
    select * from {{ ref('fct_invoice_lines') }}
),

fact_total as (
    select
        {{ revenue() }} as revenue_amount
    from invoice_lines
),

model_totals as (
    {% for model_name in revenue_models %}
    select
        '{{ model_name }}' as model_name,
        sum(revenue_amount) as revenue_amount
    from {{ ref(model_name) }}
    {% if not loop.last %}union all{% endif %}
    {% endfor %}
),

final as (
    select
        model_name,
        model_totals.revenue_amount as model_revenue_amount,
        fact_total.revenue_amount as fact_revenue_amount
    from model_totals
    cross join fact_total
    where model_totals.revenue_amount is distinct from fact_total.revenue_amount
)

select * from final
