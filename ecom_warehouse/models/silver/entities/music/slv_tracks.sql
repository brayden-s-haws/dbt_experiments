with

tracks as (
    select * from {{ ref('brz_track') }}
),

renamed as (
    select
        "TrackId" as track_id,
        "Name" as track_name,
        "AlbumId" as album_id,
        "MediaTypeId" as media_type_id,
        "GenreId" as genre_id,
        "Composer" as composer,
        "Milliseconds" as duration_milliseconds,
        "Bytes" as file_size_bytes,
        {{ to_amount('"UnitPrice"') }} as list_price_amount
    from tracks
),

final as (
    select
        track_id,
        track_name,
        album_id,
        media_type_id,
        genre_id,
        composer,
        duration_milliseconds,
        file_size_bytes,
        list_price_amount
    from renamed
)

select * from final
