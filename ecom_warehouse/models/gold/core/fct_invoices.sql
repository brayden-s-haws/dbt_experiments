with

invoices as (
    select * from {{ ref('slv_invoices') }}
),

invoice_lines as (
    select * from {{ ref('slv_invoice_lines') }}
),

invoice_line_counts as (
    select
        invoice_id,
        count(*) as invoice_line_count
    from invoice_lines
    group by invoice_id
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(['i.invoice_id']) }} as invoice_key,
        i.invoice_id,
        i.invoice_date,
        {{ dbt_utils.generate_surrogate_key(['i.customer_id']) }} as customer_key,
        i.billing_city,
        i.billing_state,
        i.billing_country,
        i.billing_postal_code,
        coalesce(ilc.invoice_line_count, 0)::integer as invoice_line_count,
        i.invoice_total_amount
    from invoices i
    left join invoice_line_counts ilc on i.invoice_id = ilc.invoice_id
)

select * from final
