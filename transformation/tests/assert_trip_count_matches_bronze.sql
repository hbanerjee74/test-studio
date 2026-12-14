-- Fails when silver.trips does not hold exactly one row per bronze trip row.
-- A population check: it counts the bronze sources directly and never reuses a
-- predicate from the model, so a union that dropped a service cannot pass.
with counts as (

    select
        (select count(*) from {{ ref('trips') }})                    as silver_trip_count,
        (select count(*) from {{ source('bronze', 'yellow_tripdata') }})
      + (select count(*) from {{ source('bronze', 'green_tripdata') }}) as bronze_trip_count

)

select
    silver_trip_count,
    bronze_trip_count
from counts
where silver_trip_count <> bronze_trip_count