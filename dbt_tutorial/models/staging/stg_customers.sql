with

customers as (
    select * from {{ ref('customers') }}
),

cleaned as (
    select
        id as customer_id,
        first_name,
        last_name,
        email,
        created_at
    from customers
),

final as (
    select * from cleaned
)

select * from final
