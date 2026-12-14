{{ config(
    materialized='table',
    access='public',
    contract={'enforced': true}
) }}

-- Daily revenue by pickup zone and service (design gold-daily-zone-revenue
-- D-01..D-08). Revenue is attributed to the pickup zone only, so no dollar is
-- counted twice; every silver row stays in the population and negative totals
-- net out. A pickup location with no lookup row keeps its id and reads as
-- 'Unknown' in the descriptive columns.
with trips as (

    select * from {{ ref('trips') }}

),

zones as (

    select * from {{ ref('stg_taxi_zone_lookup') }}

)

select
    cast(t.trip_date as date)                                        as pickup_date,
    cast(t.service_type as varchar)                                  as service_type,
    cast(t.pickup_location_id as integer)                            as pickup_location_id,
    cast(coalesce(z.borough, 'Unknown') as varchar)                  as pickup_borough,
    cast(coalesce(z.zone, 'Unknown') as varchar)                     as pickup_zone,
    cast(coalesce(z.service_zone, 'Unknown') as varchar)             as pickup_service_zone,
    cast(count(*) as bigint)                                         as trip_count,
    cast(sum(t.total_amount) as double)                              as revenue_amount,
    cast(sum(t.fare_amount) as double)                               as fare_amount,
    cast(sum(t.tip_amount) as double)                                as tip_amount,
    cast(sum(t.tolls_amount) as double)                              as tolls_amount,
    cast(sum(t.passenger_count) as bigint)                           as total_passengers,
    cast(count(t.passenger_count) as bigint)                         as trips_with_passenger_count,
    cast(count(*) filter (where t.tip_amount > 0) as bigint)         as tipped_trip_count
from trips t
left join zones z
    on t.pickup_location_id = z.location_id
group by
    t.trip_date,
    t.service_type,
    t.pickup_location_id,
    z.borough,
    z.zone,
    z.service_zone