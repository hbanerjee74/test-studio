-- Fails when the monthly mart does not conserve the silver trip population:
-- its trip_count must sum to the silver row count and its revenue_amount to
-- sum(total_amount). Revenue is compared with a 1e-6 tolerance because the
-- mart sums group totals, whose floating-point addition order differs from a
-- single sum over the source rows.
with mart as (

    select
        sum(trip_count)     as trip_count,
        sum(revenue_amount) as revenue_amount
    from {{ ref('monthly_service_summary') }}

),

silver as (

    select
        count(*)            as trip_count,
        sum(total_amount)   as revenue_amount
    from {{ ref('trips') }}

)

select
    mart.trip_count     as mart_trip_count,
    silver.trip_count   as silver_trip_count,
    mart.revenue_amount as mart_revenue_amount,
    silver.revenue_amount as silver_revenue_amount
from mart
cross join silver
where mart.trip_count is distinct from silver.trip_count
   or mart.revenue_amount is null
   or silver.revenue_amount is null
   or abs(mart.revenue_amount - silver.revenue_amount) > 1e-6