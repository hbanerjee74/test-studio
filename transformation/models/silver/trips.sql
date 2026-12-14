{{ config(
    materialized='table',
    access='protected',
    contract={'enforced': true}
) }}

-- One row per trip across both services (design silver-trips D-01).
-- trip_id is a content hash over the natural key: service, vendor, both
-- timestamps, both location ids and total_amount. The key is unique in both
-- bronze tables and is identical on every rebuild, unlike a sequence.
with unioned as (

    select * from {{ ref('stg_yellow_tripdata') }}
    union all
    select * from {{ ref('stg_green_tripdata') }}

)

select
    cast(md5(concat_ws(
        '|',
        service_type,
        cast(vendor_id as varchar),
        cast(pickup_at as varchar),
        cast(dropoff_at as varchar),
        cast(pickup_location_id as varchar),
        cast(dropoff_location_id as varchar),
        cast(total_amount as varchar)
    )) as varchar)                                   as trip_id,
    cast(service_type as varchar)                    as service_type,
    cast(vendor_id as integer)                       as vendor_id,
    cast(pickup_at as timestamp)                     as pickup_at,
    cast(dropoff_at as timestamp)                    as dropoff_at,
    cast(trip_date as date)                          as trip_date,
    cast(pickup_location_id as integer)              as pickup_location_id,
    cast(dropoff_location_id as integer)             as dropoff_location_id,
    cast(rate_code_id as bigint)                     as rate_code_id,
    cast(payment_type_id as bigint)                  as payment_type_id,
    cast(passenger_count as bigint)                  as passenger_count,
    cast(trip_distance as double)                    as trip_distance,
    cast(trip_duration_minutes as double)            as trip_duration_minutes,
    cast(fare_amount as double)                      as fare_amount,
    cast(extra as double)                            as extra,
    cast(mta_tax as double)                          as mta_tax,
    cast(tip_amount as double)                       as tip_amount,
    cast(tolls_amount as double)                     as tolls_amount,
    cast(improvement_surcharge as double)            as improvement_surcharge,
    cast(congestion_surcharge as double)             as congestion_surcharge,
    cast(airport_fee as double)                      as airport_fee,
    cast(ehail_fee as double)                        as ehail_fee,
    cast(total_amount as double)                     as total_amount,
    cast(store_and_fwd_flag as varchar)              as store_and_fwd_flag,
    cast(trip_type as bigint)                        as trip_type
from unioned