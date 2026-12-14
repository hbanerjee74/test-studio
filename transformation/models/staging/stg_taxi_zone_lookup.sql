select
    cast(LocationID as bigint) as location_id,
    cast(Borough as varchar) as borough,
    cast(Zone as varchar) as zone,
    cast(service_zone as varchar) as service_zone
from {{ source('bronze', 'taxi_zone_lookup') }}
