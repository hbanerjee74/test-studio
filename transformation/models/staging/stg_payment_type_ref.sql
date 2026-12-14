select
    cast(payment_type as bigint) as payment_type_id,
    cast(payment_type_desc as varchar) as payment_type_desc
from {{ source('bronze', 'payment_type_ref') }}