with

invoice_lines as (
    select * from {{ ref('int_invoice_lines_enriched') }}
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(['invoice_line_id']) }} as invoice_line_key,
        invoice_line_id,
        invoice_id,
        invoice_date,
        {{ dbt_utils.generate_surrogate_key(['customer_id']) }} as customer_key,
        {{ dbt_utils.generate_surrogate_key(['track_id']) }} as track_key,
        unit_price_amount,
        quantity,
        line_total_amount
    from invoice_lines
)

select * from final
