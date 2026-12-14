{{ config(materialized='view', access='protected') }}

-- 1:1 staging of the rate code lookup (design silver-lookups D-01, D-02).
select
    cast(rate_code_id as integer)      as rate_code_id,
    cast(rate_code_desc as varchar)    as rate_code_name
from {{ source('bronze', 'rate_code_ref') }}