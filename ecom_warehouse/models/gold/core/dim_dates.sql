{% set start_date = "'2009-01-01'::date" %}
{% set end_date = "'2014-01-01'::date" %}

with

spine as (
    {{ dbt_utils.date_spine(datepart="day", start_date=start_date, end_date=end_date) }}
),

final as (
    select
        date_day::date as date_day,
        extract(year from date_day)::integer as year_number,
        extract(quarter from date_day)::integer as quarter_number,
        extract(month from date_day)::integer as month_number,
        to_char(date_day, 'FMMonth') as month_name,
        to_char(date_day, 'YYYY-MM') as year_month,
        date_trunc('month', date_day)::date as month_start_date,
        date_trunc('week', date_day)::date as week_start_date,
        extract(day from date_day)::integer as day_of_month,
        extract(isodow from date_day)::integer as day_of_week_number,
        to_char(date_day, 'FMDay') as day_of_week_name,
        extract(isodow from date_day) in (6, 7) as is_weekend
    from spine
)

select * from final
