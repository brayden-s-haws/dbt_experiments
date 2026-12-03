with

lines_total as (
    select invoice_id, sum(line_total_amount) as sum_of_lines_amount
    from {{ ref('slv_invoice_lines') }}
    group by invoice_id
)

select i.invoice_id, i.invoice_total_amount, lines_total.sum_of_lines_amount
from {{ ref('slv_invoices')}} i
left join lines_total
on i.invoice_id = lines_total.invoice_id
where i.invoice_total_amount is distinct from lines_total.sum_of_lines_amount
