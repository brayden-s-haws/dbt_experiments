with

customers as (
    select * from {{ ref('brz_customer') }}
),

renamed as (
    select
        "CustomerId" as customer_id,
        "FirstName" as first_name,
        "LastName" as last_name,
        "Company" as company,
        "Address" as address,
        "City" as city,
        "State" as state,
        "Country" as country,
        "PostalCode" as postal_code,
        "Phone" as phone,
        "Fax" as fax,
        lower(trim("Email")) as email,
        "SupportRepId" as support_rep_id
    from customers
),

final as (
    select
        customer_id,
        first_name,
        last_name,
        first_name || ' ' || last_name as customer_full_name,
        company,
        address,
        city,
        state,
        country,
        postal_code,
        phone,
        fax,
        email,
        support_rep_id
    from renamed
)

select * from final
