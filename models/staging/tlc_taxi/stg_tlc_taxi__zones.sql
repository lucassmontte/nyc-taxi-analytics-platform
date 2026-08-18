with source as (

    select * from {{ source('tlc_taxi', 'taxi_zone_geom') }}

),

renamed as (

    select
        zone_id,
        zone_name,
        borough

    from source

),

deduplicated as (

    -- the source table has multiple rows per zone when a zone is made up of
    -- more than one geographic polygon (e.g. islands). Since we don't use the
    -- geometry in this project, we apply distinct on the text attributes.
    select distinct
        zone_id,
        zone_name,
        borough

    from renamed

)

select * from deduplicated
