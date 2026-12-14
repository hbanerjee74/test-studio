-- The intermediate model must conserve each service's population separately: it drops no trip and
-- invents none. Each service's count and revenue are read from that service's own staging model, so a
-- swapped service, or one service's loss masked by the other, fails here rather than hiding inside a
-- matching grand total. A dropped row paired with an exact duplicate of another row leaves both count
-- and sum unchanged, so that case is caught by `assert_int_taxi_trips_no_exact_duplicates.sql`.
-- Revenue is compared at two decimal places because `total_amount` is a binary floating-point column.
with expected as (

    select
        cast('yellow' as varchar) as service_type,
        count(*) as trip_count,
        sum(total_amount) as revenue
    from {{ ref('stg_yellow_tripdata') }}

    union all

    select
        cast('green' as varchar) as service_type,
        count(*) as trip_count,
        sum(total_amount) as revenue
    from {{ ref('stg_green_tripdata') }}

),

actual as (

    select
        cast(service_type as varchar) as service_type,
        count(*) as trip_count,
        sum(total_amount) as revenue
    from {{ ref('int_taxi_trips') }}
    group by service_type

),

compared as (

    select
        coalesce(e.service_type, a.service_type) as service_type,
        e.trip_count as expected_count,
        a.trip_count as actual_count,
        e.revenue as expected_revenue,
        a.revenue as actual_revenue
    from expected as e
    full outer join actual as a
        on e.service_type = a.service_type

)

select
    cast(service_type as varchar) as service_type,
    cast(expected_count as bigint) as expected_count,
    cast(actual_count as bigint) as actual_count,
    cast(expected_revenue as double) as expected_revenue,
    cast(actual_revenue as double) as actual_revenue
from compared
where expected_count is distinct from actual_count
    or abs(expected_revenue - actual_revenue) > 0.005