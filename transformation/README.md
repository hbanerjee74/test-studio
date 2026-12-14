# Taxi transformation project

A dbt project over this Domain's DuckDB database. It reads the six tables already landed
in the `bronze` schema and publishes a conformed silver layer and two gold marts.

```
models/sources.yml            the six bronze relations
models/silver/stg_*.sql       1:1 staging over each bronze table (views)
models/silver/trips.sql       one row per trip across yellow and green (table)
models/gold/daily_zone_revenue.sql      one row per pickup date × service × zone
models/gold/monthly_service_summary.sql one row per month × service
tests/*.sql                   population, grain and edge-period checks
```

## Run it

```bash
python /data/default-plugins/vibedata-data-engineering/0.155.1/scripts/vdbt.py build
python /data/default-plugins/vibedata-data-engineering/0.155.1/scripts/vdbt.py test --select trips
```

`vdbt` supplies the profile and the sandbox target; the project commits no `profiles.yml` and
names no target. Every model writes to the Intent's sandbox copy of the database, never to the
Domain's file.

## Layers and schemas

| Folder | Schema | Materialization | Access |
| --- | --- | --- | --- |
| `models/silver` (staging and lookups) | `silver` | `view` | `protected` |
| `models/silver/trips` | `silver` | `table` | `protected`, contract enforced |
| `models/gold` | `gold` | `table` | `public`, contract enforced |

`bronze` is read-only input, loaded by the ingestion pipeline. `silver` is internal to this
repository. `gold` is the boundary an analyst reads, so each gold mart enforces a dbt contract
with a declared `data_type` on every column.

## Assumptions

The request asked for reasonable assumptions, documented rather than asked. Each one is a
decision the code implements; change the code and this list together.

1. **Trip grain.** `silver.trips` holds one row per trip from either service. `trip_id` is
   `md5` over the pipe-joined text of `service_type`, `vendor_id`, `pickup_at`, `dropoff_at`,
   `pickup_location_id`, `dropoff_location_id` and `total_amount`. No other column separates
   two trips in these extracts, and a content hash is identical on every rebuild, unlike a
   sequence.
2. **Shared column names.** Yellow's `tpep_*` and green's `lpep_*` timestamps become
   `pickup_at`/`dropoff_at`; `VendorID`→`vendor_id`, `RatecodeID`→`rate_code_id`,
   `payment_type`→`payment_type_id`, `PULocationID`→`pickup_location_id`,
   `DOLocationID`→`dropoff_location_id`. The full column set is the union of both services'.
3. **Service-only measures are kept, not dropped.** `airport_fee` is yellow's `Airport_fee` and
   is `NULL` for green; `ehail_fee` and `trip_type` are green's and are `NULL` for yellow. A
   `NULL` there means "this service does not report it", not a missing measurement.
4. **No row is filtered.** Negative `total_amount` values are refunds and adjustments and stay
   in silver and in both marts, so each revenue figure is net. Zero-distance rows, rows whose
   duration is zero or negative, and rows with a `NULL` passenger count also stay. Excluding
   any of them is a business rule nothing in the request settles, so the marts publish coverage
   counts beside the measures instead.
5. **Trip count.** Every silver row counts as exactly one trip, including the rows above. Both
   marts conserve the silver population: their `trip_count` sums to the silver row count and
   their `revenue_amount` to `sum(total_amount)`.
6. **Durations and dates.** `trip_duration_minutes` is the dropoff-minus-pickup difference in
   seconds divided by 60, as a `DOUBLE`, so it carries the source's zeros and negatives.
   `trip_date` is the calendar date of `pickup_at`.
7. **Zero tips are not tips.** `tipped_trip_count` counts rows with `tip_amount > 0`.
   `total_passengers` sums `passenger_count` and `trips_with_passenger_count` counts the rows
   that carry one, so a `NULL` count is visible rather than read as zero.
8. **Lookups carry no synthetic "unknown" member.** Each lookup is a 1:1 staging view of its
   bronze reference table, unique on its key. `daily_zone_revenue` left-joins the zone lookup, so
   a pickup location with no lookup row is still kept: its id stays as recorded and its borough,
   zone and service zone read as `'Unknown'`. The payment, rate-code and vendor lookups are
   conformed for consumers but are not joined by a mart; trips whose rate code is `99` or `NULL`
   remain in silver unchanged.
9. **Revenue is attributed to the pickup zone.** A trip's money is counted where the trip
   started, so no dollar appears in two zones. Daily revenue is split by service type as well as
   date and zone, so yellow and green stay separable without a second mart.
10. **Only groups holding a trip are emitted.** No date × zone pair and no month appears as a
    zero row; a mart asserts nothing about a period or zone the source never covers.
11. **Edge period.** The extract covers 2024-01-08 through 2024-01-14, so January 2024 is cut
    short: it is kept and every row of it carries `is_incomplete_period = true`, while a month
    fully inside the data window carries `false`. The flag compares each month with the first
    and last pickup instant in silver, so it follows the data on every rebuild. The daily mart
    emits only days the extract covers and carries no completeness flag.
12. **Averages divide by the row population**, `trip_count`, not by a filtered subset.

## Tests

- Generic tests in each model's properties YAML: `unique` on every single-column key and
  `not_null` on keys and on measures a mart must always populate. No blocking `relationships`
  test guards `daily_zone_revenue.pickup_location_id`: D-05 keeps a trip whose pickup zone has
  no lookup row, so a referential gate would fail a wider extract for a row the design requires.
- Unit tests in the properties YAML for the branches one week of data cannot show: the union
  across services, the unknown-zone coalesce, the zero-tip rule and both sides of the
  incomplete-period flag.
- Singular SQL tests in `tests/`: the silver trip count against the two bronze counts, each
  mart's grain, each mart's conservation of trips and revenue, and a `warn`-severity count of
  daily rows whose pickup location has no zone lookup — a signal, not a gate, per D-05.

Every model and column carries a description; `vdbt docs generate` renders it.