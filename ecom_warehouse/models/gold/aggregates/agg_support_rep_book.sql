with

invoice_lines as (
    select * from {{ ref('fct_invoice_lines') }}
),

customers as (
    select * from {{ ref('dim_customers') }}
),

employees as (
    select * from {{ ref('dim_employees') }}
),

dates as (
    select * from {{ ref('dim_dates') }}
),

months as (
    select distinct
        month_start_date,
        year_month
    from dates
),

reps as (
    select distinct
        employees.employee_key,
        employees.employee_full_name
    from employees
    inner join customers on customers.support_rep_employee_key = employees.employee_key
),

spine as (
    select
        months.month_start_date,
        months.year_month,
        reps.employee_key,
        reps.employee_full_name
    from months
    cross join reps
),

rep_sales_lines as (
    select
        customers.customer_key,
        customers.support_rep_employee_key,
        dates.month_start_date,
        invoice_lines.invoice_id,
        invoice_lines.line_total_amount
    from invoice_lines
    inner join customers on invoice_lines.customer_key = customers.customer_key
    inner join dates on invoice_lines.invoice_date = dates.date_day
),

monthly_rep_totals as (
    select
        spine.employee_key,
        spine.employee_full_name,
        spine.month_start_date,
        spine.year_month,
        {{ revenue() }} as revenue_amount,
        count(distinct rep_sales_lines.customer_key) as active_customer_count,
        count(distinct rep_sales_lines.invoice_id) as invoice_count
    from spine
    left join rep_sales_lines on spine.month_start_date = rep_sales_lines.month_start_date and spine.employee_key = rep_sales_lines.support_rep_employee_key
    group by spine.employee_key, spine.employee_full_name, spine.month_start_date, spine.year_month
),

final as (
    select
        employee_key,
        employee_full_name,
        month_start_date,
        year_month,
        revenue_amount,
        active_customer_count,
        invoice_count
    from monthly_rep_totals
)

select * from final
