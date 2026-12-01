with

invoice_lines as (
    select * from {{ ref('fct_invoice_lines') }}
),

customers as (
    select * from {{ ref('dim_customers') }}
),

customer_sales as (
    select
        customers.customer_key,
        customers.customer_full_name,
        count(distinct invoice_lines.invoice_id) as invoice_count,
        max(invoice_lines.invoice_date) as last_invoice_date,
        min(invoice_lines.invoice_date) as first_invoice_date,
        {{ revenue() }} as lifetime_revenue_amount
    from customers
    left join invoice_lines on customers.customer_key = invoice_lines.customer_key
    group by customers.customer_key, customers.customer_full_name
),

final as (
    select
        customer_key,
        customer_full_name,
        first_invoice_date,
        last_invoice_date,
        last_invoice_date - first_invoice_date as days_between_first_and_last,
        invoice_count,
        lifetime_revenue_amount,
        {{ to_amount('lifetime_revenue_amount / nullif(invoice_count, 0)') }} as average_order_amount
    from customer_sales
)

select * from final
