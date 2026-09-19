with

orders as (
    select * from {{ ref('orders') }}
),

cleaned as (
    select
        id as order_id,
        user_id as customer_id,
        order_date,
        lower(trim(status)) as status,
        total_amount
    from orders
),

final as (
    select * from cleaned
)

select * from final