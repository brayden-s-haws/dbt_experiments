{% docs customer %}
A person that buys from the store. Each customer is billed on invoices and is assigned one employee as their support representative.
{% enddocs %}

{% docs customer_id %}
The natural business key for a customer.
{% enddocs %}

{% docs employee %}
A staff member of the store. Every employee reports to a manager except the one at the top of the org chart, and some act as support representatives for customers.
{% enddocs %}

{% docs employee_id %}
The natural business key for an employee.
{% enddocs %}

{% docs invoice %}
A record of a sale made by the store. Each invoice bills one customer, and its line detail lives in invoice_lines.
{% enddocs %}

{% docs invoice_id %}
The natural business key for an invoice.
{% enddocs %}
