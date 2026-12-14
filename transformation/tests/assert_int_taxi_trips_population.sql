-- The intermediate model must conserve the population of the two staging models: it drops no trip
-- and invents none. The expected count is summed from the staging models directly, so this test
-- never reuses a filter of the model it checks.
with staging_total as (

    select count(*) as trip_count from {{ ref('stg_yellow_tripdata') }}
    union all
    select count(*) as trip_count from {{ ref('stg_green_tripdata') }}

),

expected as (

    select sum(trip_count) as trip_count from staging_total

),

actual as (

    select count(*) as trip_count from {{ ref('int_taxi_trips') }}

)

select
    cast(a.trip_count as bigint) as actual_count,
    cast(e.trip_count as bigint) as expected_count
from actual as a
cross join expected as e
where a.trip_count <> e.trip_count