with

invoice_lines as (
    select * from {{ ref('slv_invoice_lines') }}
),

invoices as (
    select * from {{ ref('slv_invoices') }}
),

final as (
    select
        invoice_lines.invoice_line_id,
        invoice_lines.invoice_id,
        invoice_lines.track_id,
        invoice_lines.unit_price_amount,
        invoice_lines.quantity,
        invoice_lines.line_total_amount,
        invoices.customer_id,
        invoices.invoice_date
    from invoice_lines
    left join invoices on invoices.invoice_id = invoice_lines.invoice_id
)

select * from final
