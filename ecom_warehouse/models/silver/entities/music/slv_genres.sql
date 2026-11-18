with

genres as (
    select * from {{ ref('brz_genre') }}
),

renamed as (
    select
        "GenreId" as genre_id,
        "Name" as genre_name
    from genres
),

final as (
    select
        genre_id,
        genre_name
    from renamed
)

select * from final
