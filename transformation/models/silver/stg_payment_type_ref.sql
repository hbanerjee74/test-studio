{{ config(materialized='view', access='protected') }}

-- 1:1 staging of the payment type lookup (design silver-lookups D-01, D-02).
select
    cast(payment_type as integer)          as payment_type_id,
    cast(payment_type_desc as varchar)     as payment_type_name
from {{ source('bronze', 'payment_type_ref') }}