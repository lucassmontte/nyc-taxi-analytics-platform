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

    -- a tabela fonte tem múltiplas linhas por zona quando a zona é composta
    -- por mais de um polígono geográfico (ex.: ilhas). Como não usamos a
    -- geometria neste projeto, aplicamos distinct nos atributos textuais.
    select distinct
        zone_id,
        zone_name,
        borough

    from renamed

)

select * from deduplicated