with source as (

    select * from {{ source('tlc_taxi', 'tlc_yellow_trips_2022') }}

),

renamed as (

    select
        'yellow' as service_type,
        vendor_id,
        pickup_datetime,
        dropoff_datetime,
        cast(passenger_count as int64) as passenger_count,
        trip_distance,
        rate_code,
        store_and_fwd_flag,
        payment_type,
        fare_amount,
        extra,
        mta_tax,
        tip_amount,
        tolls_amount,
        imp_surcharge,
        airport_fee,
        total_amount,
        pickup_location_id,
        dropoff_location_id,
        -- colunas exclusivas do green ficam nulas aqui para permitir o union
        cast(null as string) as trip_type,
        cast(null as numeric) as ehail_fee

    from source
    where pickup_datetime is not null
      and dropoff_datetime is not null
      and dropoff_datetime > pickup_datetime
      and data_file_year = {{ var('taxi_data_year') }}
      and data_file_month between {{ var('taxi_start_month') }} and {{ var('taxi_end_month') }}

)

select * from renamed
