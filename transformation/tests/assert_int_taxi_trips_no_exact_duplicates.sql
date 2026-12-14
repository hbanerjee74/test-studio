-- `int_taxi_trips` rests on the assumption that the source publishes no natural trip key and that a
-- record is unique per row, so a record repeated in full is a duplicated load and must fail. Grouping
-- over the built relation's whole column list, not over the model's own query, returns any row that
-- appears more than once with its repeat count.
with grouped as (

    select
        *,
        count(*) as duplicate_count
    from {{ ref('int_taxi_trips') }}
    group by all

)

select *
from grouped
where duplicate_count > 1