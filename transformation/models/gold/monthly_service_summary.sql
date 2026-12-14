{{ config(
    materialized='table',
    access='public',
    contract={'enforced': true}
) }}

-- Monthly summary by service (design gold-monthly-service-summary D-01..D-07).
-- The mart reads the conformed trip grain directly: the daily mart aggregates
-- over zones and its averages do not roll up. A month is marked incomplete
-- when the data window does not cover its first and last calendar day, a rule
-- that follows the data on every rebuild rather than a hardcoded list.
with trips as (

    select * from {{ ref('trips') }}

),

bounds as (

    select
        min(pickup_at) as first_pickup_at,
        max(pickup_at) as last_pickup_at
    from trips

),

monthly as (

    select
        cast(date_trunc('month', pickup_at) as date) as month_start,
        cast(service_type as varchar)                as service_type,
        cast(count(distinct trip_date) as bigint)    as active_days,
        cast(count(*) as bigint)                     as trip_count,
        cast(sum(total_amount) as double)            as revenue_amount,
        cast(sum(fare_amount) as double)             as fare_amount,
        cast(sum(tip_amount) as double)              as tip_amount,
        cast(sum(tolls_amount) as double)            as tolls_amount,
        cast(sum(passenger_count) as bigint)         as total_passengers,
        cast(count(passenger_count) as bigint)       as trips_with_passenger_count,
        cast(count(*) filter (where tip_amount > 0) as bigint) as tipped_trip_count,
        cast(sum(trip_distance) / count(*) as double)          as avg_trip_distance_miles,
        cast(sum(trip_duration_minutes) / count(*) as double)  as avg_trip_duration_minutes
    from trips
    group by 1, 2

)

select
    cast(m.month_start as date)                     as month_start,
    cast(m.service_type as varchar)                 as service_type,
    cast(case
        when cast(b.first_pickup_at as date) <= m.month_start
         and cast(b.last_pickup_at as date) >= last_day(m.month_start)
            then false
        else true
    end as boolean)                                 as is_incomplete_period,
    cast(m.active_days as bigint)                   as active_days,
    cast(m.trip_count as bigint)                    as trip_count,
    cast(m.revenue_amount as double)                as revenue_amount,
    cast(m.fare_amount as double)                   as fare_amount,
    cast(m.tip_amount as double)                    as tip_amount,
    cast(m.tolls_amount as double)                  as tolls_amount,
    cast(m.total_passengers as bigint)              as total_passengers,
    cast(m.trips_with_passenger_count as bigint)    as trips_with_passenger_count,
    cast(m.tipped_trip_count as bigint)             as tipped_trip_count,
    cast(m.revenue_amount / m.trip_count as double)          as avg_revenue_per_trip,
    cast(m.avg_trip_distance_miles as double)                as avg_trip_distance_miles,
    cast(m.avg_trip_duration_minutes as double)              as avg_trip_duration_minutes
from monthly m
cross join bounds b