with

playlist_tracks as (
    select * from {{ ref('brz_playlist_track') }}
),

renamed as (
    select
        "PlaylistId" as playlist_id,
        "TrackId" as track_id
    from playlist_tracks
),

final as (
    select
        playlist_id,
        track_id
    from renamed
)

select * from final
