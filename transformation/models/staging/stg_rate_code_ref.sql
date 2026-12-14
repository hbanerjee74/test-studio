select
    cast(rate_code_id as bigint) as rate_code_id,
    cast(rate_code_desc as varchar) as rate_code_desc
from {{ source('bronze', 'rate_code_ref') }}
