with trips as (

    select
        cast('yellow' as varchar) as service_type,
        cast(vendor_id as integer) as vendor_id,
        cast(pickup_at as timestamp) as pickup_at,
        cast(dropoff_at as timestamp) as dropoff_at,
        cast(passenger_count as bigint) as passenger_count,
        cast(trip_distance as double) as trip_distance,
        cast(rate_code_id as bigint) as rate_code_id,
        cast(store_and_fwd_flag as varchar) as store_and_fwd_flag,
        cast(pickup_location_id as bigint) as pickup_location_id,
        cast(dropoff_location_id as bigint) as dropoff_location_id,
        cast(payment_type as bigint) as payment_type_id,
        cast(fare_amount as double) as fare_amount,
        cast(extra as double) as extra,
        cast(mta_tax as double) as mta_tax,
        cast(tip_amount as double) as tip_amount,
        cast(tolls_amount as double) as tolls_amount,
        cast(improvement_surcharge as double) as improvement_surcharge,
        cast(total_amount as double) as total_amount,
        cast(congestion_surcharge as double) as congestion_surcharge,
        cast(airport_fee as double) as airport_fee,
        cast(null as double) as ehail_fee,
        cast(null as bigint) as trip_type
    from {{ ref('stg_yellow_tripdata') }}

    union all

    select
        cast('green' as varchar) as service_type,
        cast(vendor_id as integer) as vendor_id,
        cast(pickup_at as timestamp) as pickup_at,
        cast(dropoff_at as timestamp) as dropoff_at,
        cast(passenger_count as bigint) as passenger_count,
        cast(trip_distance as double) as trip_distance,
        cast(rate_code_id as bigint) as rate_code_id,
        cast(store_and_fwd_flag as varchar) as store_and_fwd_flag,
        cast(pickup_location_id as bigint) as pickup_location_id,
        cast(dropoff_location_id as bigint) as dropoff_location_id,
        cast(payment_type as bigint) as payment_type_id,
        cast(fare_amount as double) as fare_amount,
        cast(extra as double) as extra,
        cast(mta_tax as double) as mta_tax,
        cast(tip_amount as double) as tip_amount,
        cast(tolls_amount as double) as tolls_amount,
        cast(improvement_surcharge as double) as improvement_surcharge,
        cast(total_amount as double) as total_amount,
        cast(congestion_surcharge as double) as congestion_surcharge,
        cast(null as double) as airport_fee,
        cast(ehail_fee as double) as ehail_fee,
        cast(trip_type as bigint) as trip_type
    from {{ ref('stg_green_tripdata') }}

)

select
    cast(t.service_type as varchar) as service_type,
    cast(t.vendor_id as integer) as vendor_id,
    cast(t.pickup_at as timestamp) as pickup_at,
    cast(t.dropoff_at as timestamp) as dropoff_at,
    cast(t.pickup_at as date) as pickup_date,
    cast(t.dropoff_at as date) as dropoff_date,
    cast(t.passenger_count as bigint) as passenger_count,
    cast(t.trip_distance as double) as trip_distance,
    cast(t.rate_code_id as bigint) as rate_code_id,
    cast(t.store_and_fwd_flag as varchar) as store_and_fwd_flag,
    cast(t.pickup_location_id as bigint) as pickup_location_id,
    cast(t.dropoff_location_id as bigint) as dropoff_location_id,
    cast(t.payment_type_id as bigint) as payment_type_id,
    cast(t.fare_amount as double) as fare_amount,
    cast(t.extra as double) as extra,
    cast(t.mta_tax as double) as mta_tax,
    cast(t.tip_amount as double) as tip_amount,
    cast(t.tolls_amount as double) as tolls_amount,
    cast(t.improvement_surcharge as double) as improvement_surcharge,
    cast(t.total_amount as double) as total_amount,
    cast(t.congestion_surcharge as double) as congestion_surcharge,
    cast(t.airport_fee as double) as airport_fee,
    cast(t.ehail_fee as double) as ehail_fee,
    cast(t.trip_type as bigint) as trip_type,
    cast(v.vendor_name as varchar) as vendor_name,
    cast(p.payment_type_desc as varchar) as payment_type_desc,
    cast(r.rate_code_desc as varchar) as rate_code_desc,
    cast(zu.borough as varchar) as pickup_borough,
    cast(zu.zone as varchar) as pickup_zone,
    cast(zu.service_zone as varchar) as pickup_service_zone,
    cast(zd.borough as varchar) as dropoff_borough,
    cast(zd.zone as varchar) as dropoff_zone,
    cast(zd.service_zone as varchar) as dropoff_service_zone
from trips as t
left join {{ ref('stg_vendor_ref') }} as v
    on t.vendor_id = v.vendor_id
left join {{ ref('stg_payment_type_ref') }} as p
    on t.payment_type_id = p.payment_type_id
left join {{ ref('stg_rate_code_ref') }} as r
    on t.rate_code_id = r.rate_code_id
left join {{ ref('stg_taxi_zone_lookup') }} as zu
    on t.pickup_location_id = zu.location_id
left join {{ ref('stg_taxi_zone_lookup') }} as zd
    on t.dropoff_location_id = zd.location_id