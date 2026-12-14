with window_bounds as (

    select
        cast(min(pickup_date) as date) as window_start,
        cast(max(pickup_date) as date) as window_end
    from {{ ref('int_taxi_trips') }}

),

monthly_service as (

    select
        cast(date_trunc('month', pickup_date) as date) as month_start,
        cast(service_type as varchar) as service_type,
        cast(count(*) as bigint) as trip_count,
        cast(sum(total_amount) as double) as revenue,
        cast(count(passenger_count) as bigint) as trips_with_passenger_count
    from {{ ref('int_taxi_trips') }}
    group by
        cast(date_trunc('month', pickup_date) as date),
        cast(service_type as varchar)

)

select
    cast(m.month_start as date) as month_start,
    cast(m.service_type as varchar) as service_type,
    cast(m.trip_count as bigint) as trip_count,
    cast(m.revenue as double) as revenue,
    cast(m.trips_with_passenger_count as bigint) as trips_with_passenger_count,
    cast(
        b.window_start <= m.month_start
        and b.window_end >= cast(last_day(m.month_start) as date)
        as boolean
    ) as is_complete_period
from monthly_service as m
cross join window_bounds as b