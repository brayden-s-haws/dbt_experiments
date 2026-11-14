with

media_types as (
    select * from {{ ref('brz_media_type') }}
),

renamed as (
    select
        "MediaTypeId" as media_type_id,
        "Name" as media_type_name
    from media_types
),

final as (
    select
        media_type_id,
        media_type_name
    from renamed
)

select * from final
