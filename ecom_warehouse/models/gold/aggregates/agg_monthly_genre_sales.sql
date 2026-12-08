with

invoice_lines as (
    select * from {{ ref('fct_invoice_lines') }}
),

tracks as (
    select * from {{ ref('dim_tracks') }}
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

genres as (
    select distinct
        genre_id,
        genre_name
    from tracks
),

spine as (
    select
        months.month_start_date,
        months.year_month,
        genres.genre_id,
        genres.genre_name
    from months
    cross join genres
),

genre_sales_lines as (
    select
        tracks.genre_id,
        dates.month_start_date,
        invoice_lines.quantity,
        invoice_lines.line_total_amount
    from invoice_lines
    inner join tracks on invoice_lines.track_key = tracks.track_key
    inner join dates on invoice_lines.invoice_date = dates.date_day
),

monthly_genre_totals as (
    select
        spine.genre_id,
        spine.genre_name,
        spine.month_start_date,
        spine.year_month,
        {{ revenue() }} as revenue_amount,
        coalesce(sum(genre_sales_lines.quantity), 0) as units_sold_count
    from spine
    left join genre_sales_lines on spine.month_start_date = genre_sales_lines.month_start_date and spine.genre_id = genre_sales_lines.genre_id
    group by spine.month_start_date, spine.year_month, spine.genre_id, spine.genre_name
),

final as (
    select
        month_start_date,
        year_month,
        genre_id,
        genre_name,
        revenue_amount,
        units_sold_count,
        revenue_amount / nullif(sum(revenue_amount) over (partition by month_start_date), 0) as share_of_month_revenue
    from monthly_genre_totals
)

select * from final
