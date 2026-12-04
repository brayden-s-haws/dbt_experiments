with

invoice_lines as (
    select * from {{ ref('fct_invoice_lines') }}
),

invoices as (
    select * from {{ ref('fct_invoices') }}
),

dates as (
    select * from {{ ref('dim_dates') }}
),

years as (
    select distinct
        year_number
    from dates
),

countries as (
    select distinct
        billing_country
    from invoices
),

spine as (
    select
        year_number,
        billing_country
    from years
    cross join countries
),

country_sales_lines as (
    select
        invoices.billing_country,
        dates.year_number,
        invoice_lines.invoice_id,
        invoice_lines.customer_key,
        invoice_lines.line_total_amount
    from invoice_lines
    inner join invoices on invoice_lines.invoice_id = invoices.invoice_id
    inner join dates on invoices.invoice_date = dates.date_day
),

yearly_country_totals as (
    select
        spine.billing_country,
        spine.year_number,
        {{ revenue() }} as revenue_amount,
        count(distinct country_sales_lines.invoice_id) as invoice_count,
        count(distinct country_sales_lines.customer_key) as customer_count
    from spine
    left join country_sales_lines on spine.year_number = country_sales_lines.year_number and spine.billing_country is not distinct from country_sales_lines.billing_country
    group by spine.billing_country, spine.year_number
),

final as (
    select
        billing_country,
        year_number,
        revenue_amount,
        invoice_count,
        customer_count
    from yearly_country_totals
)

select * from final
