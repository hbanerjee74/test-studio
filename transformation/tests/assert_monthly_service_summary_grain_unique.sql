-- Fails when the monthly mart's declared grain
-- (month_start × service_type) is not unique.
select
    month_start,
    service_type,
    count(*) as row_count
from {{ ref('monthly_service_summary') }}
group by 1, 2
having count(*) > 1