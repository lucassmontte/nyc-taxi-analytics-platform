with yellow as (

    select * from {{ ref('stg_tlc_taxi__yellow_trips') }}

),

green as (

    select * from {{ ref('stg_tlc_taxi__green_trips') }}

),

unioned as (

    select * from yellow
    union all
    select * from green

),

final as (

    select
        {{ dbt_utils.generate_surrogate_key(['service_type', 'vendor_id', 'pickup_datetime', 'dropoff_datetime', 'pickup_location_id', 'dropoff_location_id', 'trip_distance']) }} as trip_id,
        service_type,
        vendor_id,
        pickup_datetime,
        dropoff_datetime,
        timestamp_diff(dropoff_datetime, pickup_datetime, second) as trip_duration_seconds,
        passenger_count,
        trip_distance,
        rate_code,
        payment_type,
        fare_amount,
        extra,
        mta_tax,
        tip_amount,
        tolls_amount,
        imp_surcharge,
        coalesce(airport_fee, 0) as airport_fee,
        total_amount,
        pickup_location_id,
        dropoff_location_id,
        date(pickup_datetime) as pickup_date

    from unioned
    -- basic quality filters: remove trips with implausible duration or distance
    where trip_distance > 0
      and trip_distance < 200
      and timestamp_diff(dropoff_datetime, pickup_datetime, second) between 30 and 21600
      -- remove financial reversal/void records (same trip, mirrored negative
      -- amounts), identified during data quality validation
      and total_amount >= 0

)

select * from final
