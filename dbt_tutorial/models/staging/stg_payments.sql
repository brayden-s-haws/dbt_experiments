with

payments as (
    select * from {{ ref('payments') }}
),

cleaned as (
    select
        id as payment_id,
        order_id,
        lower(trim(payment_method)) as payment_method,
        amount,
        paid_at
    from payments
),

final as (
    select * from cleaned
)

select * from final