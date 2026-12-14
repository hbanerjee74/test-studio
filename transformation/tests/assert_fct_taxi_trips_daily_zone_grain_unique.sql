-- The daily zone mart's grain is (pickup_date, pickup_location_id): each pair must appear once.
-- Grouping over the built relation, not over the model's own query, so this proves the mart's grain
-- rather than restating the aggregate.
with grain as (

    select
        pickup_date,
        pickup_location_id,
        count(*) as row_count
    from {{ ref('fct_taxi_trips_daily_zone') }}
    group by pickup_date, pickup_location_id

)

select
    cast(pickup_date as date) as pickup_date,
    cast(pickup_location_id as bigint) as pickup_location_id,
    cast(row_count as bigint) as row_count
from grain
where row_count > 1