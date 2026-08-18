{{
    config(
        materialized='table',
        cluster_by=['pickup_date', 'service_type', 'pickup_location_id']
    )
}}

with trips as (

    select * from {{ ref('int_tlc_taxi__trips_unioned') }}

)

select
    trip_id,
    service_type,
    vendor_id,
    pickup_datetime,
    dropoff_datetime,
    pickup_date,
    trip_duration_seconds,
    passenger_count,
    trip_distance,
    rate_code,
    payment_type,
    pickup_location_id,
    dropoff_location_id,
    fare_amount,
    extra,
    mta_tax,
    tip_amount,
    tolls_amount,
    imp_surcharge,
    airport_fee,
    total_amount

from trips