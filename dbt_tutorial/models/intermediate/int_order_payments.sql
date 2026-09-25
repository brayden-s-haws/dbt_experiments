with

payments as (
    select * from {{ ref('stg_payments') }}
),

aggregate_payments as (
    select
        order_id,
        count(payment_id) as payment_count,
        sum(case when payment_method = 'credit_card' then amount else 0::numeric(10,2) end)::numeric(10,2) as credit_card_amount,
        sum(case when payment_method = 'gift_card' then amount else 0::numeric(10,2) end)::numeric(10,2) as gift_card_amount,
        sum(amount)::numeric(10,2) as total_paid_amount
    from payments
    group by order_id
),

final as (
    select * from aggregate_payments
)

select * from final
