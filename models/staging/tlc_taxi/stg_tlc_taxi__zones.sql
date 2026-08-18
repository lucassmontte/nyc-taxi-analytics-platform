with source as (

    select * from {{ source('tlc_taxi', 'taxi_zone_geom') }}

),

renamed as (

    select
        zone_id,
        zone_name,
        borough

    from source

)

select * from renamed
