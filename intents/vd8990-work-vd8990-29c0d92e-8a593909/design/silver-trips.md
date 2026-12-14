---
intent: 8a593909-b5d2-425e-9154-14178747d60a
artifacts: [stg_yellow_tripdata, stg_green_tripdata, trips]
---

# silver trips

## Decisions

- `D-01` One row per trip across both services. `trip_id` is `md5` over the pipe-joined text of `service_type`, `vendor_id`, `pickup_at`, `dropoff_at`, `pickup_location_id`, `dropoff_location_id` and `total_amount`; no other column can distinguish two trips in these extracts, and the natural key carries no duplicate in either bronze table (Verification § Discovery). Source: R-03.
- `D-02` Staging is 1:1 with each bronze trip table: it renames the source's capitalised columns, casts each to a declared type and adds the literal `service_type`. It joins, filters and aggregates nothing. Source: R-03; `layer-roles.md` § Silver.
- `D-03` The conformed column set is the union of both services' shared columns. Yellow's `tpep_*` and green's `lpep_*` timestamps become `pickup_at`/`dropoff_at`; `VendorID`→`vendor_id`, `RatecodeID`→`rate_code_id`, `payment_type`→`payment_type_id`, `PULocationID`→`pickup_location_id`, `DOLocationID`→`dropoff_location_id`. Source: R-04.
- `D-04` A measure only one service carries is kept, not dropped: `airport_fee` is yellow's `Airport_fee`, NULL for green; `ehail_fee` and `trip_type` are green's, NULL for yellow. A NULL there means "this service does not report it", which the column description states. Source: R-04.
- `D-05` `trip_date` is `cast(pickup_at as date)`; `trip_duration_minutes` is the difference in seconds divided by 60 as a double, so it can be zero or negative when the source is. Source: R-04, R-06.
- `D-06` No row is filtered: negative `total_amount` values are refunds/adjustments and are kept, zero-distance and non-positive-duration rows are kept, and NULL `passenger_count` stays NULL. Filtering is a business rule nothing in the request settles, and the marts publish coverage counts instead. Source: requirement § Business decisions — "keep every row".
- `D-07` `silver.trips` enforces a dbt contract with a `data_type` on every column and `not_null` on `trip_id`, `service_type`, `pickup_at`, `dropoff_at`, `pickup_location_id`, `dropoff_location_id`; `trip_id` also carries a `unique` test. Source: R-03, R-04, R-08.

## Grain

One row per trip, across both services, keyed by the deterministic `trip_id` of D-01.

- Alternatives rejected: one row per trip per service in separate relations (would not be one
  grain, which is what R-03 asks for), and one row per trip keyed on a source row number
  (yellow and green number their rows independently, so the key collides across services).

## Artifacts

- `transformation/models/silver/stg_yellow_tripdata.sql` — `model`, `view`, relation `silver.stg_yellow_tripdata`; depends on `source('bronze', 'yellow_tripdata')`; output: the conformed columns of D-03/D-04 with `service_type = 'yellow'`.
- `transformation/models/silver/stg_green_tripdata.sql` — `model`, `view`, relation `silver.stg_green_tripdata`; depends on `source('bronze', 'green_tripdata')`; output: the same column set with `service_type = 'green'`.
- `transformation/models/silver/trips.sql` — `model`, `table`, relation `silver.trips`; depends on both staging models; output: the contract of D-07.
- `transformation/models/silver/trips.yml` — the two staging models' and `trips`' properties: descriptions, declared `data_type`s, `not_null`/`unique`/`relationships` tests.

## Rejected

- Generating a surrogate integer key from a sequence — the sandbox sequence is not rebuilt by a dbt run, so the key could not be reproduced; a content hash is deterministic on every rebuild.
- Dropping refunds and zero-distance rows from silver — that would hide them from every mart without a stated business rule.
- Conforming to only the columns both services share — that would discard `airport_fee`, `ehail_fee` and `trip_type`, which the request's "shared column names" does not ask to lose.

## Consumers

- `gold.daily_zone_revenue` and `gold.monthly_service_summary`, and any future mart reading the conformed trip grain.

## History

- 2026-12-14 — 8a593909 — initial design of the conformed trip grain — D-01..D-07 — terms: none new (the Domain keeps no CONTEXT.md) — approved: "Do requirements, design and build without asking questions: make reasonable assumptions and document them in the repository."
