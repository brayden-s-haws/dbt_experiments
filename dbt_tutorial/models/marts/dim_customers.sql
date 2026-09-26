with

customers as (
    select * from {{ ref('stg_customers') }}
),

orders as (
    select * from {{ ref('stg_orders') }}
),

aggregated_orders as (
    select
        customer_id,
        count(order_id) as order_count,
        min(order_date)::date as first_order_date,
        max(order_date)::date as most_recent_order_date,
        sum(total_amount)::numeric(10,2) as lifetime_spend_amount
    from orders
    group by customer_id
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(['c.customer_id'])}} as customer_key,
        c.customer_id,
        c.first_name,
        c.last_name,
        c.email,
        coalesce(o.order_count, 0) as order_count,
        o.first_order_date,
        o.most_recent_order_date,
        coalesce(o.lifetime_spend_amount, 0::numeric(10,2)) as lifetime_spend_amount
    from customers c
    left join aggregated_orders o on c.customer_id = o.customer_id
)

select * from final