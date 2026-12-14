-- Fails when the daily mart's declared grain
-- (pickup_date × service_type × pickup_location_id) is not unique.
select
    pickup_date,
    service_type,
    pickup_location_id,
    count(*) as row_count
from {{ ref('daily_zone_revenue') }}
group by 1, 2, 3
having count(*) > 1