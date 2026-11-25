with

customers as (
    select * from {{ ref('slv_customers') }}
),

employees as (
    select * from {{ ref('slv_employees') }}
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(['c.customer_id']) }} as customer_key,
        c.customer_id,
        c.first_name,
        c.last_name,
        c.customer_full_name,
        c.company,
        c.city,
        c.state,
        c.country,
        c.postal_code,
        c.email,
        case when c.support_rep_id is not null then {{ dbt_utils.generate_surrogate_key(['c.support_rep_id']) }} end as support_rep_employee_key,
        e.employee_full_name as support_rep_full_name
    from customers c
    left join employees e on c.support_rep_id = e.employee_id
)

select * from final
