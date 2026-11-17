with

invoice_lines as (
    select * from {{ ref('brz_invoice_line') }}
),

renamed as (
    select
        "InvoiceLineId" as invoice_line_id,
        "InvoiceId" as invoice_id,
        "TrackId" as track_id,
        {{ to_amount('"UnitPrice"') }} as unit_price_amount,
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
        {{ to_amount('unit_price_amount * quantity') }} as line_total_amount
    from renamed
)

select * from final
