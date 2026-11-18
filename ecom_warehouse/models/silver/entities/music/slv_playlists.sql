with

playlists as (
    select * from {{ ref('brz_playlist') }}
),

renamed as (
    select
        "PlaylistId" as playlist_id,
        "Name" as playlist_name
    from playlists
),

final as (
    select
        playlist_id,
        playlist_name
    from renamed
)

select * from final
