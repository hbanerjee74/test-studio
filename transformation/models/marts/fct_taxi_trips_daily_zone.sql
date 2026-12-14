with daily_zone as (

    select
        cast(pickup_date as date) as pickup_date,
        cast(pickup_location_id as bigint) as pickup_location_id,
        cast(pickup_zone as varchar) as pickup_zone,
        cast(pickup_borough as varchar) as pickup_borough,
        cast(count(*) as bigint) as trip_count,
        cast(sum(total_amount) as double) as revenue,
        cast(count(passenger_count) as bigint) as trips_with_passenger_count
    from {{ ref('int_taxi_trips') }}
    group by
        cast(pickup_date as date),
        cast(pickup_location_id as bigint),
        cast(pickup_zone as varchar),
        cast(pickup_borough as varchar)

)

select
    cast(pickup_date as date) as pickup_date,
    cast(pickup_location_id as bigint) as pickup_location_id,
    cast(pickup_zone as varchar) as pickup_zone,
    cast(pickup_borough as varchar) as pickup_borough,
    cast(trip_count as bigint) as trip_count,
    cast(revenue as double) as revenue,
    cast(trips_with_passenger_count as bigint) as trips_with_passenger_count
from daily_zone