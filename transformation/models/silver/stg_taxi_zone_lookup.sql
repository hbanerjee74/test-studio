{{ config(materialized='view', access='protected') }}

-- 1:1 staging of the TLC zone lookup (design silver-lookups D-01). No dedupe:
-- a duplicate key must fail the unique test rather than collapse silently.
select
    cast(LocationID as bigint)      as location_id,
    cast(Borough as varchar)        as borough,
    cast(Zone as varchar)           as zone,
    cast(service_zone as varchar)   as service_zone
from {{ source('bronze', 'taxi_zone_lookup') }}