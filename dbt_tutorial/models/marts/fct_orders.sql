{{ config(
    materialized='incremental',
    unique_key='order_id',
    on_schema_change='fail'
) }}

with

orders as (
    select * from {{ ref('stg_orders') }}
),

payments_by_order as (
    select * from {{ ref('int_order_payments') }}
),

joined as (
    select
        o.order_id,
        o.customer_id,
        o.order_date,
        o.status as order_status,
        o.total_amount,
        coalesce(po.total_paid_amount, 0::numeric(10,2)) as total_amount_paid, -- orders with no payment show amount of 0.00 paid
        coalesce(po.payment_count, 0) as total_payment_count -- orders with no payment show payment count of 0
    from orders o
    left join payments_by_order po on o.order_id = po.order_id
),

final as (
    select
        order_id,
        customer_id,
        order_date,
        order_status,
        total_amount,
        total_amount_paid,
        total_payment_count,
        (total_amount - total_amount_paid)::numeric(10,2) as amount_due,
        total_amount_paid = total_amount as is_fully_paid
    from joined
)

select * from final

{% if is_incremental() %}
where order_date > (select max(order_date) from {{ this }})
{% endif %}