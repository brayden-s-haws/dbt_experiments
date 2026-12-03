select
    month_start_date,
    sum(share_of_month_revenue) as share_sum
from {{ ref('agg_monthly_genre_sales') }}
group by month_start_date
-- Months with no sales are null, so the sum is null and having drops them.
having sum(share_of_month_revenue) not between 0.999999 and 1.000001