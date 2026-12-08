with

invoice_lines as (
    select * from {{ ref('fct_invoice_lines') }}
),

dates as (
    select * from {{ ref('dim_dates') }}
),

monthly_sales as (
    select
        dates.month_start_date,
        dates.year_month,
        {{ revenue() }} as revenue_amount,
        count(distinct invoice_lines.invoice_id) as invoice_count,
        count(distinct invoice_lines.customer_key) as active_customer_count,
        coalesce(sum(invoice_lines.quantity), 0) as units_sold_count
    from dates
    left join invoice_lines on dates.date_day = invoice_lines.invoice_date
    group by dates.month_start_date, dates.year_month
),

final as (
    select
        month_start_date,
        year_month,
        revenue_amount,
        invoice_count,
        active_customer_count,
        units_sold_count,
        {{ to_amount('revenue_amount / nullif(invoice_count, 0)') }} as average_order_amount
    from monthly_sales
)

select * from final
