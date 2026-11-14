with

invoice_lines as (
    select * from {{ ref('brz_invoice_line') }}
),

renamed as (
    select
        "InvoiceLineId" as invoice_line_id,
        "InvoiceId" as invoice_id,
        "TrackId" as track_id,
        "UnitPrice"::numeric(12,2) as unit_price_amount,
        "Quantity" as quantity
    from invoice_lines
),

final as (
    select
        invoice_line_id,
        invoice_id,
        track_id,
        unit_price_amount,
        quantity,
        (unit_price_amount * quantity)::numeric(12,2) as line_total_amount
    from renamed
)

select * from final
