with

invoice_lines as (
    select * from {{ ref('fct_invoice_lines') }}
),

tracks as (
    select * from {{ ref('dim_tracks') }}
),

track_sales as (
    select
        tracks.track_key,
        tracks.track_name,
        tracks.album_title,
        tracks.genre_name,
        tracks.artist_name,
        tracks.media_type_name,
        coalesce(sum(invoice_lines.quantity), 0) as units_sold_count,
        {{ revenue() }} as revenue_amount
    from tracks
    left join invoice_lines on tracks.track_key = invoice_lines.track_key
    group by tracks.track_key, tracks.track_name, tracks.album_title, tracks.genre_name, tracks.artist_name, tracks.media_type_name
),

final as (
    select
        track_key,
        track_name,
        album_title,
        genre_name,
        artist_name,
        media_type_name,
        units_sold_count,
        revenue_amount,
        units_sold_count > 0 as has_sold
    from track_sales
)

select * from final
