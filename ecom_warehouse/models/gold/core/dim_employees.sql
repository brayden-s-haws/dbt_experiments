with

employees as (
    select * from {{ ref('slv_employees') }}
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(['e.employee_id']) }} as employee_key,
        e.employee_id,
        e.first_name,
        e.last_name,
        e.employee_full_name,
        e.title,
        e.hire_date,
        e.city,
        e.state,
        e.country,
        e.email,
        case when e.manager_employee_id is not null then {{ dbt_utils.generate_surrogate_key(['e.manager_employee_id']) }} end as manager_employee_key,
        e.manager_employee_id,
        em.employee_full_name as manager_full_name,
        em.title as manager_title
    from employees e
    left join employees em on e.manager_employee_id = em.employee_id
)

select * from final
