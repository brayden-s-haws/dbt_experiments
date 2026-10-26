with

employees as (
    select * from {{ ref('brz_employee') }}
),

renamed as (
    select
        "EmployeeId" as employee_id,
        "LastName" as last_name,
        "FirstName" as first_name,
        "Title" as title,
        "ReportsTo" as manager_employee_id,
        "BirthDate"::date as birth_date,
        "HireDate"::date as hire_date,
        "Address" as address,
        "City" as city,
        "State" as state,
        "Country" as country,
        "PostalCode" as postal_code,
        "Phone" as phone,
        "Fax" as fax,
        lower(trim("Email")) as email
    from employees
),

final as (
    select
        employee_id,
        first_name,
        last_name,
        first_name || ' ' || last_name as employee_full_name,
        title,
        manager_employee_id,
        birth_date,
        hire_date,
        address,
        city,
        state,
        country,
        postal_code,
        phone,
        fax,
        email
    from renamed
)

select * from final
