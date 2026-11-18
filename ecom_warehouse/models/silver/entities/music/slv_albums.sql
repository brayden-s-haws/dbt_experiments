with

albums as (
    select * from {{ ref('brz_album') }}
),

renamed as (
    select
        "AlbumId" as album_id,
        "Title" as album_title,
        "ArtistId" as artist_id
    from albums
),

final as (
    select
        album_id,
        album_title,
        artist_id
    from renamed
)

select * from final
