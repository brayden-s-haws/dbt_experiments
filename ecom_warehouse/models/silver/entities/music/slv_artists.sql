with

artists as (
    select * from {{ ref('brz_artist') }}
),

renamed as (
    select
        "ArtistId" as artist_id,
        "Name" as artist_name
    from artists
),

final as (
    select
        artist_id,
        artist_name
    from renamed
)

select * from final
