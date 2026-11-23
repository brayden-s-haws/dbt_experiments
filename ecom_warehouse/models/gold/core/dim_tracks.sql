with

tracks as (
    select * from {{ ref('int_tracks_enriched') }}
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(['track_id']) }} as track_key,
        track_id,
        track_name,
        composer,
        duration_milliseconds,
        file_size_bytes,
        list_price_amount,
        album_id,
        album_title,
        artist_id,
        artist_name,
        genre_id,
        genre_name,
        media_type_id,
        media_type_name,
        media_category,
        is_protected
    from tracks
)

select * from final
