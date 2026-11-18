with

tracks as (
    select * from {{ ref('slv_tracks') }}
),

albums as (
    select * from {{ ref('slv_albums') }}
),

artists as (
    select * from {{ ref('slv_artists') }}
),

genres as (
    select * from {{ ref('slv_genres') }}
),

media_types as (
    select * from {{ ref('slv_media_types') }}
),

final as (
    select
        tracks.track_id,
        tracks.track_name,
        tracks.composer,
        tracks.duration_milliseconds,
        tracks.file_size_bytes,
        tracks.list_price_amount,
        albums.album_id,
        albums.album_title,
        artists.artist_id,
        artists.artist_name,
        genres.genre_id,
        genres.genre_name,
        media_types.media_type_id,
        media_types.media_type_name,
        media_types.media_category,
        media_types.is_protected
    from tracks
    left join albums on tracks.album_id = albums.album_id
    left join artists on albums.artist_id = artists.artist_id
    left join genres on tracks.genre_id = genres.genre_id
    left join media_types on tracks.media_type_id = media_types.media_type_id
)

select * from final