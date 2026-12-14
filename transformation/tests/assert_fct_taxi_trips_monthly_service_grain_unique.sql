-- The monthly service mart's grain is (month_start, service_type): each pair must appear once.
-- Grouping over the built relation, not over the model's own query, so this proves the mart's grain
-- rather than restating the aggregate.
with grain as (

    select
        month_start,
        service_type,
        count(*) as row_count
    from {{ ref('fct_taxi_trips_monthly_service') }}
    group by month_start, service_type

)

select
    cast(month_start as date) as month_start,
    cast(service_type as varchar) as service_type,
    cast(row_count as bigint) as row_count
from grain
where row_count > 1