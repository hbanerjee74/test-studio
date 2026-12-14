-- Warn, never fail: design D-05 of the daily mart keeps a trip whose pickup
-- location has no zone-lookup row, publishing its id with 'Unknown' descriptive
-- columns. A blocking `relationships` test would therefore fail a wider extract
-- for a row the design requires, so referential integrity is a monitored signal
-- (D-09). This returns one row per unmatched pickup location with the trips it
-- carries, so the warn output names the ids rather than only a total.
{{ config(severity='warn') }}

select
    d.pickup_location_id,
    sum(d.trip_count)   as trip_count,
    min(d.pickup_date)  as first_pickup_date,
    max(d.pickup_date)  as last_pickup_date
from {{ ref('daily_zone_revenue') }} d
left join {{ ref('stg_taxi_zone_lookup') }} z
    on d.pickup_location_id = z.location_id
where z.location_id is null
group by d.pickup_location_id