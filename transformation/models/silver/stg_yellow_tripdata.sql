{{ config(materialized='view', access='protected') }}

-- One row per yellow trip exactly as bronze records it: rename to the shared
-- column names, cast each to its declared type, add the literal service type.
-- Nothing is joined, filtered or aggregated (design silver-trips D-02).
select
    cast('yellow' as varchar)                                                as service_type,
    cast(VendorID as integer)                                                as vendor_id,
    cast(tpep_pickup_datetime as timestamp)                                  as pickup_at,
    cast(tpep_dropoff_datetime as timestamp)                                 as dropoff_at,
    cast(tpep_pickup_datetime as date)                                       as trip_date,
    cast(PULocationID as integer)                                            as pickup_location_id,
    cast(DOLocationID as integer)                                            as dropoff_location_id,
    cast(RatecodeID as bigint)                                               as rate_code_id,
    cast(payment_type as bigint)                                             as payment_type_id,
    cast(passenger_count as bigint)                                          as passenger_count,
    cast(trip_distance as double)                                            as trip_distance,
    cast(date_diff('second', tpep_pickup_datetime, tpep_dropoff_datetime)
         / 60.0 as double)                                                   as trip_duration_minutes,
    cast(fare_amount as double)                                              as fare_amount,
    cast(extra as double)                                                    as extra,
    cast(mta_tax as double)                                                  as mta_tax,
    cast(tip_amount as double)                                               as tip_amount,
    cast(tolls_amount as double)                                             as tolls_amount,
    cast(improvement_surcharge as double)                                    as improvement_surcharge,
    cast(congestion_surcharge as double)                                     as congestion_surcharge,
    cast(Airport_fee as double)                                              as airport_fee,
    cast(null as double)                                                     as ehail_fee,
    cast(total_amount as double)                                             as total_amount,
    cast(store_and_fwd_flag as varchar)                                      as store_and_fwd_flag,
    cast(null as bigint)                                                     as trip_type
from {{ source('bronze', 'yellow_tripdata') }}