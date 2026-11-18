with

invoices as (
    select * from {{ ref('brz_invoice') }}
),

renamed as (
    select
        "InvoiceId" as invoice_id,
        "CustomerId" as customer_id,
        "InvoiceDate"::date as invoice_date,
        "BillingAddress" as billing_address,
        "BillingCity" as billing_city,
        "BillingState" as billing_state,
        "BillingCountry" as billing_country,
        "BillingPostalCode" as billing_postal_code,
        {{ to_amount('"Total"') }} as invoice_total_amount
    from invoices
),

final as (
    select
        invoice_id,
        customer_id,
        invoice_date,
        billing_address,
        billing_city,
        billing_state,
        billing_country,
        billing_postal_code,
        invoice_total_amount
    from renamed
)

select * from final
