-- Fails when the published is_incomplete_period flag disagrees with the data
-- window. The expected flag is recomputed from the silver pickup dates in the
-- test, not trusted from the model: a month is complete only when the window
-- covers both its first and its last calendar day. Read from the mart's own
-- month_start values, so the check keeps holding for a wider extract.
with data_window as (

    select
        min(trip_date) as first_trip_date,
        max(trip_date) as last_trip_date
    from {{ ref('trips') }}

),

months as (

    select distinct month_start
    from {{ ref('monthly_service_summary') }}

),

expected as (

    select
        m.month_start,
        case
            when w.first_trip_date <= m.month_start
             and w.last_trip_date >= last_day(m.month_start)
                then false
            else true
        end as expected_incomplete_period
    from months m
    cross join data_window w

)

select
    s.month_start,
    s.service_type,
    s.is_incomplete_period,
    e.expected_incomplete_period
from {{ ref('monthly_service_summary') }} s
join expected e
    on s.month_start = e.month_start
where s.is_incomplete_period is distinct from e.expected_incomplete_period