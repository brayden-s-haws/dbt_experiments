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
        media_type_name,
        case
            when media_type_name in ('MPEG audio file', 'Protected AAC audio file', 'Purchased AAC audio file', 'AAC audio file') then 'audio'
            when media_type_name = 'Protected MPEG-4 video file' then 'video'
            else null
        end as media_category,
        media_type_name ilike 'Protected%' as is_protected
    from renamed
)

select * from final
