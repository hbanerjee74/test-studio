{{ config(materialized='view', access='protected') }}

-- One row per green trip exactly as bronze records it, on the same column
-- names and types as the yellow staging model. Green carries ehail_fee and
-- trip_type; airport_fee is not reported by this service and stays NULL
-- (design silver-trips D-02, D-04).
select
    cast('green' as varchar)                                                 as service_type,
    cast(VendorID as integer)                                                as vendor_id,
    cast(lpep_pickup_datetime as timestamp)                                  as pickup_at,
    cast(lpep_dropoff_datetime as timestamp)                                 as dropoff_at,
    cast(lpep_pickup_datetime as date)                                       as trip_date,
    cast(PULocationID as integer)                                            as pickup_location_id,
    cast(DOLocationID as integer)                                            as dropoff_location_id,
    cast(RatecodeID as bigint)                                               as rate_code_id,
    cast(payment_type as bigint)                                             as payment_type_id,
    cast(passenger_count as bigint)                                          as passenger_count,
    cast(trip_distance as double)                                            as trip_distance,
    cast(date_diff('second', lpep_pickup_datetime, lpep_dropoff_datetime)
         / 60.0 as double)                                                   as trip_duration_minutes,
    cast(fare_amount as double)                                              as fare_amount,
    cast(extra as double)                                                    as extra,
    cast(mta_tax as double)                                                  as mta_tax,
    cast(tip_amount as double)                                               as tip_amount,
    cast(tolls_amount as double)                                             as tolls_amount,
    cast(improvement_surcharge as double)                                    as improvement_surcharge,
    cast(congestion_surcharge as double)                                     as congestion_surcharge,
    cast(null as double)                                                     as airport_fee,
    cast(ehail_fee as double)                                                as ehail_fee,
    cast(total_amount as double)                                             as total_amount,
    cast(store_and_fwd_flag as varchar)                                      as store_and_fwd_flag,
    cast(trip_type as bigint)                                                as trip_type
from {{ source('bronze', 'green_tripdata') }}