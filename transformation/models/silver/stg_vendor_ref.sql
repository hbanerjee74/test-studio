{{ config(materialized='view', access='protected') }}

-- 1:1 staging of the vendor lookup (design silver-lookups D-01).
select
    cast(vendor_id as integer)     as vendor_id,
    cast(vendor_name as varchar)   as vendor_name
from {{ source('bronze', 'vendor_ref') }}